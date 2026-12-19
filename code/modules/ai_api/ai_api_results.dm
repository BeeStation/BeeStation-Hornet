// Handling of finished requests: errors, rate limits, usage and cost.

/// Processes a request whose HTTP call has finished or timed out, then calls its callback.
/datum/controller/subsystem/ai_api/proc/handle_finished_request(datum/ai_api_request/request)
	var/list/headers = request.read_http_result()
	request.read_api_error()
	if(isnull(request.error) && isnull(request.response))
		request.error = "response was not valid JSON"
	request.error = key_holder.scrub(request.error)

	note_rate_limit_result(request, headers)
	record_usage(request)
	total_requests++
	if(request.error)
		total_errors++
		last_error = request.error
		log_activity(request.source_name || AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_ERROR, request.error)

	request.complete()

	// Reactions come after the callback so the requester always hears about its own result first.
	if(request.usage)
		show_cost_line(request)
	if(request.status_code == AI_API_HTTP_UNAUTHORIZED || request.status_code == AI_API_HTTP_FORBIDDEN)
		kill(null, "the API rejected the key (HTTP [request.status_code])")
	else if(cost_limit > 0 && total_cost >= cost_limit)
		kill(null, "cost limit reached ($[round(total_cost, 0.01)] of $[cost_limit])")

/// Starts or clears the backoff depending on the response.
/datum/controller/subsystem/ai_api/proc/note_rate_limit_result(datum/ai_api_request/request, list/headers)
	if(request.status_code == AI_API_HTTP_RATE_LIMITED || request.status_code == AI_API_HTTP_OVERLOADED)
		limiter.note_rate_limited(get_retry_after(headers))
	else if(!isnull(request.status_code))
		limiter.note_success()

/// Returns the retry-after header in seconds, or null. Header name case is not guaranteed.
/datum/controller/subsystem/ai_api/proc/get_retry_after(list/headers)
	if(!islist(headers))
		return null
	for(var/header_name in headers)
		if(LOWER_TEXT(header_name) == "retry-after")
			return text2num("[headers[header_name]]")
	return null

/// Reads the usage object, prices it, and adds it to the totals.
/datum/controller/subsystem/ai_api/proc/record_usage(datum/ai_api_request/request)
	var/list/usage = request.response?["usage"]
	if(!islist(usage))
		return
	request.usage = usage
	request.cost = calculate_cost(request.model, usage)
	total_cost += request.cost
	total_input_tokens += pricing.count_tokens(usage, "input_tokens")
	total_output_tokens += pricing.count_tokens(usage, "output_tokens")
	total_cache_write_tokens += pricing.count_tokens(usage, "cache_creation_input_tokens")
	total_cache_read_tokens += pricing.count_tokens(usage, "cache_read_input_tokens")
	cost_ledger.record(request.source_name || AI_API_ACTIVITY_SOURCE_SYSTEM, request.cost, pricing.count_all_input_tokens(usage), pricing.count_tokens(usage, "output_tokens"))

/// Logs what a response cost and how much came from the prompt cache, and tells the owner if online.
/datum/controller/subsystem/ai_api/proc/show_cost_line(datum/ai_api_request/request)
	var/list/usage = request.usage
	log_activity(request.source_name || AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_USAGE, "$[round(request.cost, 0.0001)], input [pricing.count_tokens(usage, "input_tokens")], output [pricing.count_tokens(usage, "output_tokens")], \
		cache read [pricing.count_tokens(usage, "cache_read_input_tokens")], cache write [pricing.count_tokens(usage, "cache_creation_input_tokens")], cache hit [pricing.get_cache_hit_percent(usage)]%")
	if(!show_cost_to_owner)
		return
	var/line = "\[AI API] [request.source_name || "request"]: $[round(request.cost, 0.0001)] \
		(in [pricing.count_tokens(usage, "input_tokens")], out [pricing.count_tokens(usage, "output_tokens")], \
		cache read [pricing.count_tokens(usage, "cache_read_input_tokens")], cache write [pricing.count_tokens(usage, "cache_creation_input_tokens")], hit [pricing.get_cache_hit_percent(usage)]%) - total $[round(total_cost, 0.01)]"
	notify_owner(span_notice(line))
