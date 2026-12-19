// Status text for owner and admin displays.

/// Returns text lines describing the current state. Never includes the key.
/datum/controller/subsystem/ai_api/proc/get_status_lines()
	RETURN_TYPE(/list)
	var/list/lines = list()
	lines += "Enabled: [enabled ? "yes" : "no"]"
	lines += "Killed: [killed ? "YES, owner must re-enable" : "no"]"
	lines += "API key set: [has_api_key() ? "yes" : "no"]"
	lines += "Model: [model] ([get_model_display_name(model)])"
	lines += "Cyborg model: [cyborg_model] ([get_model_display_name(cyborg_model)])"
	lines += "Endpoint: [endpoint]"
	lines += "Poll interval: [poll_interval / 10]s, max batch [max_batch], max tokens [max_tokens], max concurrent [max_concurrent], timeout [request_timeout]s, cache TTL [cache_ttl]"
	lines += "Cost limit: [cost_limit > 0 ? "$[cost_limit]" : "none"], show cost to owner: [show_cost_to_owner ? "yes" : "no"]"
	lines += "Price overrides (input/output/cache write/cache read): [pricing.overrides.Join(" / ")]"
	lines += "Requests: [total_requests] ([total_errors] errors), in flight [length(limiter.in_flight)], queued [length(limiter.queue)], backoff [limiter.get_backoff_remaining()]s"
	lines += "Tokens: in [total_input_tokens], out [total_output_tokens], cache write [total_cache_write_tokens], cache read [total_cache_read_tokens]"
	lines += "Total cost: $[round(total_cost, 0.0001)]"
	lines += "Last error: [last_error || "none"]"
	lines += "Compact threshold: [compact_threshold] tokens"
	for(var/datum/ai_api_brain/brain as anything in brains)
		lines += brain.get_status_line()
	return lines
