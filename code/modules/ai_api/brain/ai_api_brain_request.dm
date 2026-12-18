// Building and sending requests. Layout: tools, system, then messages with the cache breakpoint on the
// last history block and the volatile trailing context after it.

/// Sends the current history to the model as part of a turn.
/datum/ai_api_brain/proc/send_turn_request()
	last_request_time = REALTIMEOFDAY
	var/datum/callback/on_complete = CALLBACK(src, PROC_REF(on_turn_response))
	pending_request = SSai_api.send_request(build_request_body(TRUE), on_complete, source_name, FALSE, get_beta_headers())
	if(!pending_request)
		end_turn()

/// Returns the request body. The trailing context is left out of compaction requests.
/datum/ai_api_brain/proc/build_request_body(include_trailing)
	return list(
		"tools" = tool_definitions,
		"system" = get_system_prompt(),
		"messages" = build_messages(include_trailing),
	)

/// Returns the beta headers needed when a compaction block is, or may be, in the request.
/datum/ai_api_brain/proc/get_beta_headers()
	return compaction_block ? list(AI_API_BETA_COMPACTION) : null

/// Returns the messages: compaction block, then history with the breakpoint and trailing context on the last message.
/datum/ai_api_brain/proc/build_messages(include_trailing)
	var/list/messages = list()
	if(compaction_block)
		messages += list(list("role" = "assistant", "content" = list(compaction_block)))
	var/history_length = length(history)
	if(!history_length)
		return messages
	messages += history.Copy(1, history_length)
	messages += list(build_final_message(history[history_length], include_trailing))
	return messages

/// Returns a copy of the last history message with the cache breakpoint on its last block and the trailing context after it.
/datum/ai_api_brain/proc/build_final_message(list/message, include_trailing)
	var/list/content = message["content"]
	if(!islist(content))
		content = list(make_text_block("[content]"))
	content = content.Copy()
	var/list/last_block = content[length(content)]
	last_block = last_block.Copy()
	last_block["cache_control"] = SSai_api.get_cache_control()
	content[length(content)] = last_block
	if(include_trailing && message["role"] == "user")
		var/trailing = get_trailing_context()
		if(length(trailing))
			content += list(make_text_block(trailing))
	return list("role" = message["role"], "content" = content)
