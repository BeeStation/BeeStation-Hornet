// Compaction: replacing the history with a summary the API writes.
//
// The request carries exactly the messages of the last request sent (the first last_sent_count history messages),
// with nothing appended, so it ends on a user message and the turns after it can be kept unchanged after the block.

/// Returns TRUE if a compaction is wanted and safe now. Only called between turns.
/datum/ai_api_brain/proc/needs_compaction()
	if(!can_compact())
		return FALSE
	return compact_requested || last_total_tokens > SSai_api.compact_threshold

/// Returns TRUE if the messages of the last request can be summarised: no backoff, no open tool call, ending on a user or system message.
/datum/ai_api_brain/proc/can_compact()
	if(compaction_cooldown > 0 || last_sent_count <= 0 || last_sent_count > length(history) || has_unanswered_tool_use())
		return FALSE
	var/list/last_sent_message = history[last_sent_count]
	return last_sent_message["role"] != "assistant"

/// Asks for a compaction after the current turn. Used by the compact_history tool.
/datum/ai_api_brain/proc/request_compaction()
	compact_requested = TRUE

/// Sends a compaction request: same model, system and tools as the last request, and exactly its messages.
/datum/ai_api_brain/proc/start_compaction()
	last_request_time = REALTIMEOFDAY
	compaction_sent_count = last_sent_count
	// The last request wrote a cache entry at the end of this prefix, so the summarised messages are read from the cache.
	var/list/body = build_request_body(compaction_sent_count, list(compaction_sent_count, prior_sent_count))
	body["max_tokens"] = AI_API_COMPACTION_MAX_TOKENS
	body["compaction"] = list("type" = "summarize", "instructions" = AI_API_COMPACTION_INSTRUCTIONS)
	var/datum/callback/on_complete = CALLBACK(src, PROC_REF(on_compaction_response))
	pending_request = SSai_api.send_request(body, on_complete, "[source_name] (compaction)", FALSE, get_beta_headers(TRUE))
	if(!pending_request)
		compaction_cooldown = AI_API_COMPACTION_RETRY_TURNS

/// Callback for a compaction request. Without a summary the history is kept and compaction waits AI_API_COMPACTION_RETRY_TURNS turns.
/datum/ai_api_brain/proc/on_compaction_response(datum/ai_api_request/request)
	if(request != pending_request)
		return
	pending_request = null
	compact_requested = FALSE
	var/list/summary = request.error ? null : find_compaction_block(request.response)
	if(!summary)
		compaction_cooldown = AI_API_COMPACTION_RETRY_TURNS
		SSai_api.log_activity(source_name, AI_API_ACTIVITY_ERROR, "Compaction produced no summary, retrying in [AI_API_COMPACTION_RETRY_TURNS] turns[request.error ? ": [request.error]" : ""].")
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
	// The next request starts a new prefix, so the old sizes no longer point at anything.
	last_sent_count = 0
	prior_sent_count = 0
	last_total_tokens = 0
	forget_offered_tools()
	last_compaction_time = world.time
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_COMPACTION, summary["content"])
