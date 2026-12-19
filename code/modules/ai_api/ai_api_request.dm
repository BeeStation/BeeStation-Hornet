GENERAL_PROTECT_DATUM(/datum/ai_api_request)

/**
 * A single Messages API request and, once finished, its result.
 *
 * The on_complete callback is invoked with this datum as its only argument, exactly once, whatever happens.
 * It is protected like /datum/http_request because it carries the request that holds the key in its headers.
 */
/datum/ai_api_request
	/// The decoded response body, or null.
	var/list/response
	/// HTTP status code, or null if there was no HTTP response.
	var/status_code
	/// Error text (never containing the key), or null on success.
	var/error
	/// Cost of this request in USD.
	var/cost = 0
	/// The decoded usage object from the response, or null.
	var/list/usage
	/// What asked for this, shown in cost lines.
	var/source_name
	/// Model id the request was made with, used for pricing.
	var/model
	/// Called with this datum when the request finishes.
	var/datum/callback/on_complete
	/// TRUE once on_complete has been invoked.
	var/completed = FALSE
	/// JSON encoded request body, held until the response is read so a rejected request can be saved.
	var/body_json
	/// Value for the anthropic-beta header, or null.
	var/beta_header
	/// The in-flight HTTP request. Its headers contain the key.
	var/datum/http_request/http
	/// REALTIMEOFDAY when the request was sent.
	var/started_at = 0

/datum/ai_api_request/New(list/body, datum/callback/on_complete, source_name)
	. = ..()
	src.on_complete = on_complete
	src.source_name = source_name
	model = body["model"]
	body_json = ai_api_json_encode(body)

/datum/ai_api_request/Destroy()
	on_complete = null
	http = null
	return ..()

/// Sends the request over rust-g. Does not block.
/datum/ai_api_request/proc/send(endpoint, datum/ai_api_key/key_holder, timeout_seconds)
	http = new()
	http.prepare(RUSTG_HTTP_METHOD_POST, endpoint, body_json, key_holder.get_headers(beta_header), timeout_seconds = timeout_seconds)
	started_at = REALTIMEOFDAY
	http.begin_async()

/// Returns TRUE if the HTTP request has finished.
/datum/ai_api_request/proc/is_http_done()
	return !http || http.is_complete()

/// Returns TRUE if the request has been in flight longer than the allowed time.
/datum/ai_api_request/proc/is_timed_out(timeout_seconds)
	var/elapsed = REALTIMEOFDAY - started_at
	return elapsed > (timeout_seconds + AI_API_TIMEOUT_GRACE_SECONDS) SECONDS

/// Reads the finished HTTP request into status_code and response. Returns the response headers.
/datum/ai_api_request/proc/read_http_result()
	if(http.in_progress)
		// Still waiting on rust-g after our own deadline, so give up on it.
		http = null
		error = "request timed out"
		return null
	var/datum/http_response/http_response = http.into_response()
	http = null
	if(http_response.errored)
		error = "network error: [copytext(http_response.error, 1, 200)]"
		if(findtext(http_response.error, AI_API_RUSTG_CLIENT_ERROR_TEXT))
			read_client_error(http_response)
			save_rejected_body()
		return null
	status_code = http_response.status_code
	if(status_code >= AI_API_HTTP_CLIENT_ERROR_MIN && status_code <= AI_API_HTTP_CLIENT_ERROR_MAX)
		save_rejected_body()
	try
		response = json_decode(http_response.body)
	catch
		response = null
	if(!islist(response))
		response = null
	return http_response.headers

/// Takes the status code out of the error text rust-g gives for a 4xx, and decodes the body if rust-g kept one, so read_api_error() can use them.
/datum/ai_api_request/proc/read_client_error(datum/http_response/http_response)
	var/code_start = findtext(http_response.error, AI_API_RUSTG_CLIENT_ERROR_TEXT)
	var/parsed_code = text2num(copytext(http_response.error, code_start + length("status code "), code_start + length("status code ") + 3))
	if(!parsed_code)
		return
	status_code = parsed_code
	if(!length(http_response.body))
		return
	try
		response = json_decode(http_response.body)
	catch
		response = null
	if(!islist(response))
		response = null

/// Fills error from an API error body or the status code, if the status was not a success.
/datum/ai_api_request/proc/read_api_error()
	if(isnull(status_code) || (status_code >= AI_API_HTTP_OK_MIN && status_code <= AI_API_HTTP_OK_MAX))
		return
	var/list/error_data = response ? response["error"] : null
	if(islist(error_data))
		error = "[error_data["type"]]: [error_data["message"]]"
	else
		error = "HTTP [status_code]"

/// Invokes the callback, once only.
/datum/ai_api_request/proc/complete()
	if(completed)
		return
	completed = TRUE
	http = null
	body_json = null
	on_complete?.Invoke(src)

/**
 * Saves the body of a request the API rejected to the round's log folder, replacing the last one saved.
 *
 * rust-g drops the body of a 4xx response, so the API's explanation is lost and this is the only way to see what was
 * wrong. The body never holds the key, which is only sent in a header.
 */
/datum/ai_api_request/proc/save_rejected_body()
	if(body_json)
		rustg_file_write(body_json, "[GLOB.log_directory]/[AI_API_REJECTED_REQUEST_FILE]")
