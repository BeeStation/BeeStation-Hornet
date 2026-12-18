GENERAL_PROTECT_DATUM(/datum/ai_api_limiter)

/**
 * Queue and rate limiter for API requests.
 *
 * Why it works this way: the subsystem fires about once a second and starts at most one request per fire,
 * which gives the base rate. A concurrency cap bounds spend and load, and the queue is capped so a spammy
 * source cannot grow memory without limit. After a 429/529 nothing new starts until the backoff expires.
 */
/datum/ai_api_limiter
	/// Requests waiting to be sent, oldest first.
	var/list/datum/ai_api_request/queue = list()
	/// Requests that have been sent and are awaiting a result.
	var/list/datum/ai_api_request/in_flight = list()
	/// REALTIMEOFDAY before which nothing new may start.
	var/backoff_until = 0
	/// Number of rate limit responses in a row, used to grow the backoff.
	var/consecutive_backoffs = 0

/// Adds a request. If the queue was full the oldest request is removed and returned so the caller can fail it.
/datum/ai_api_limiter/proc/enqueue(datum/ai_api_request/request)
	if(length(queue) >= AI_API_MAX_QUEUE_LENGTH)
		. = queue[1]
		queue.Cut(1, 2)
	queue += request

/// Returns TRUE if another request may be started right now.
/datum/ai_api_limiter/proc/can_start(max_concurrent)
	if(!length(queue) || length(in_flight) >= max_concurrent)
		return FALSE
	return REALTIMEOFDAY >= backoff_until

/// Sends the oldest queued request.
/datum/ai_api_limiter/proc/start_next(endpoint, datum/ai_api_key/key_holder, timeout_seconds)
	var/datum/ai_api_request/request = queue[1]
	queue.Cut(1, 2)
	in_flight += request
	request.send(endpoint, key_holder, timeout_seconds)

/// Returns the in-flight requests that have a result or have timed out. They are left in in_flight.
/datum/ai_api_limiter/proc/get_finished(timeout_seconds)
	. = list()
	for(var/datum/ai_api_request/request as anything in in_flight)
		if(request.is_http_done() || request.is_timed_out(timeout_seconds))
			. += request

/// Records that a request was rejected for rate limiting. retry_after is in seconds, or null.
/datum/ai_api_limiter/proc/note_rate_limited(retry_after)
	consecutive_backoffs++
	var/delay_seconds = min(AI_API_BACKOFF_BASE_SECONDS * (2 ** (consecutive_backoffs - 1)), AI_API_BACKOFF_MAX_SECONDS)
	if(isnum(retry_after) && retry_after > 0)
		delay_seconds = min(retry_after, AI_API_BACKOFF_MAX_SECONDS)
	backoff_until = REALTIMEOFDAY + delay_seconds SECONDS

/// Records a request that was not rate limited.
/datum/ai_api_limiter/proc/note_success()
	consecutive_backoffs = 0

/// Removes and returns every queued and in-flight request.
/datum/ai_api_limiter/proc/drain()
	. = queue + in_flight
	queue = list()
	in_flight = list()
	consecutive_backoffs = 0
	backoff_until = 0

/// Returns the seconds of backoff left, for status displays.
/datum/ai_api_limiter/proc/get_backoff_remaining()
	return max(0, round((backoff_until - REALTIMEOFDAY) / (1 SECONDS)))
