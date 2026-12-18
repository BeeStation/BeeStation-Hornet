// Compaction: replacing the history with a summary the API writes.

/// Returns TRUE if a compaction is wanted and safe now. Only called between turns.
/datum/ai_api_brain/proc/needs_compaction()
	if(compaction_blocked || !length(history) || has_unanswered_tool_use())
		return FALSE
	return compact_requested || last_total_tokens > SSai_api.compact_threshold

/// Asks for a compaction after the current turn. Used by the compact_history tool.
/datum/ai_api_brain/proc/request_compaction()
	compact_requested = TRUE

/// Sends a compaction request: same model, system and tools, no trailing context.
/datum/ai_api_brain/proc/start_compaction()
	last_request_time = REALTIMEOFDAY
	compaction_sent_count = length(history)
	var/list/body = build_request_body(FALSE)
	body["max_tokens"] = AI_API_COMPACTION_MAX_TOKENS
	body["compaction"] = list("type" = "summarize", "instructions" = AI_API_COMPACTION_INSTRUCTIONS)
	var/datum/callback/on_complete = CALLBACK(src, PROC_REF(on_compaction_response))
	pending_request = SSai_api.send_request(body, on_complete, "[source_name] (compaction)", FALSE, list(AI_API_BETA_COMPACTION))
	if(!pending_request)
		compaction_blocked = TRUE

/// Callback for a compaction request. Without a summary the history is kept and compaction is retried after the next turn.
/datum/ai_api_brain/proc/on_compaction_response(datum/ai_api_request/request)
	if(request != pending_request)
		return
	pending_request = null
	compact_requested = FALSE
	var/list/summary = request.error ? null : find_compaction_block(request.response)
	if(!summary)
		compaction_blocked = TRUE
		SSai_api.log_activity(source_name, AI_API_ACTIVITY_ERROR, "Compaction produced no summary, retrying after the next turn[request.error ? ": [request.error]" : ""].")
		return
	apply_compaction(summary)

/// Returns the compaction block of a response, or null if the stop reason says no summary was made.
/datum/ai_api_brain/proc/find_compaction_block(list/response)
	if(response["stop_reason"] != AI_API_STOP_COMPACTION || !islist(response["content"]))
		return null
	for(var/list/block in response["content"])
		if(block["type"] == "compaction")
			return block
	return null

/// Stores the block unchanged and removes the messages it summarises. Turns added since the request stay.
/datum/ai_api_brain/proc/apply_compaction(list/summary)
	compaction_block = summary
	history.Cut(1, min(compaction_sent_count, length(history)) + 1)
	last_total_tokens = 0
	last_compaction_time = world.time
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_COMPACTION, summary["content"])
