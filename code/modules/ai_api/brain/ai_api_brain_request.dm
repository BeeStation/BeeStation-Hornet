// Building and sending requests. Order: tools, system, history, newest message, with the laws and state last.
//
// History is append-only: a request never changes a message that an earlier request carried, because models with
// preserved thinking reject (or lose the thinking of) requests whose earlier messages changed. The trailing context is
// therefore stored in the newest user message when it is sent, and every later request repeats it byte for byte.
// Cache breakpoints sit at the end of what the last two requests carried, plus one on the compaction block.

/// Sends the current history to the model as part of a turn.
/datum/ai_api_brain/proc/send_turn_request()
	last_request_time = REALTIMEOFDAY
	store_trailing_context()
	var/list/body = build_request_body(length(history), list(last_sent_count, prior_sent_count))
	var/datum/callback/on_complete = CALLBACK(src, PROC_REF(on_turn_response))
	pending_request = SSai_api.send_request(body, on_complete, source_name, FALSE, get_beta_headers())
	if(!pending_request)
		end_turn()
		return
	note_request_sent()

/// Appends the current laws and state to the newest message, if it is a user message, and keeps them there.
/datum/ai_api_brain/proc/store_trailing_context()
	if(!length(history))
		return
	var/list/message = history[length(history)]
	if(message["role"] != "user")
		return
	var/trailing = get_trailing_context()
	if(!length(trailing))
		return
	var/list/content = message["content"]
	if(!islist(content))
		content = list(make_text_block("[content]"))
	content += list(make_text_block(trailing))
	message["content"] = content

/// Remembers how much history the request that was just queued carries.
/datum/ai_api_brain/proc/note_request_sent()
	if(last_sent_count == length(history))
		return
	prior_sent_count = last_sent_count
	last_sent_count = length(history)

/// Returns a request body with the first message_count history messages. A breakpoint goes on the last block of each count in breakpoint_counts.
/datum/ai_api_brain/proc/build_request_body(message_count, list/breakpoint_counts)
	return list(
		"model" = get_model(),
		"tools" = tool_definitions,
		"system" = get_system_prompt(),
		"messages" = build_messages(message_count, breakpoint_counts),
		"thinking" = get_thinking_config(),
	)

/// Returns the thinking setting of every request: adaptive thinking, with the reasoning summary returned so it can be logged.
/datum/ai_api_brain/proc/get_thinking_config()
	return list("type" = AI_API_THINKING_TYPE, "display" = AI_API_THINKING_DISPLAY)

/// Returns the beta headers needed when a compaction block is, or may be, in the request.
/datum/ai_api_brain/proc/get_beta_headers()
	return compaction_block ? list(AI_API_BETA_COMPACTION) : null

/// Returns the compaction block, then the first message_count history messages. At most three breakpoints are added.
/datum/ai_api_brain/proc/build_messages(message_count, list/breakpoint_counts)
	var/list/messages = list()
	if(compaction_block)
		var/list/block = compaction_block.Copy()
		block["cache_control"] = SSai_api.get_cache_control()
		messages += list(list("role" = "assistant", "content" = list(block)))
	for(var/i in 1 to min(message_count, length(history)))
		var/list/message = history[i]
		if(i in breakpoint_counts)
			message = with_cache_breakpoint(message)
		messages += list(message)
	return messages

/// Returns a copy of a message with the cache breakpoint on its last block. The stored message is not touched.
/datum/ai_api_brain/proc/with_cache_breakpoint(list/message)
	var/list/content = message["content"]
	if(!islist(content))
		content = list(make_text_block("[content]"))
	content = content.Copy()
	var/list/last_block = content[length(content)]
	if(last_block["type"] == "thinking" || last_block["type"] == "redacted_thinking")
		return message // Thinking blocks cannot carry cache_control.
	last_block = last_block.Copy()
	last_block["cache_control"] = SSai_api.get_cache_control()
	content[length(content)] = last_block
	return list("role" = message["role"], "content" = content)
