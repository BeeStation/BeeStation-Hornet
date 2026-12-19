// Request errors: keeping history valid and pausing after repeated failures.

/// Ends the turn after a failed request. The error itself was already logged by SSai_api.
/datum/ai_api_brain/proc/handle_request_failure(reason)
	close_unanswered_tool_use()
	end_turn()
	// Failures caused by the API being switched off are not the brain's fault.
	if(!SSai_api.is_active())
		return
	consecutive_failures++
	if(consecutive_failures >= AI_API_MAX_CONSECUTIVE_FAILURES)
		pause("[consecutive_failures] requests failed in a row, last error: [reason]")

/// Returns TRUE if the last history message is an assistant message with a tool_use that has no result yet.
/datum/ai_api_brain/proc/has_unanswered_tool_use()
	if(!length(history))
		return FALSE
	var/list/last_message = history[length(history)]
	if(last_message["role"] != "assistant" || !islist(last_message["content"]))
		return FALSE
	for(var/list/block in last_message["content"])
		if(block["type"] == "tool_use")
			return TRUE
	return FALSE

/// Answers any unanswered tool calls with errors, so the history stays valid for the next request.
/datum/ai_api_brain/proc/close_unanswered_tool_use()
	if(!has_unanswered_tool_use())
		return
	var/list/last_message = history[length(history)]
	var/list/results = build_tool_results(last_message["content"], FALSE)
	history += list(list("role" = "user", "content" = results))

/// Stops the brain for AI_API_PAUSE_SECONDS and tells the owner and admins.
/datum/ai_api_brain/proc/pause(reason)
	paused = TRUE
	paused_until = REALTIMEOFDAY + AI_API_PAUSE_SECONDS SECONDS
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_ERROR, "Paused for [AI_API_PAUSE_SECONDS] seconds: [reason]")
	SSai_api.notify_owner_and_admins(span_danger("\[AI API] [source_name] paused for [AI_API_PAUSE_SECONDS] seconds: [html_encode(reason)]"))

/// Ends the pause if its time is up. Returns TRUE if the brain is running again.
/datum/ai_api_brain/proc/try_resume()
	if(REALTIMEOFDAY < paused_until)
		return FALSE
	paused = FALSE
	consecutive_failures = 0
	return TRUE
