// Building and sending requests. Order: tools, system, history.
//
// History is append-only: a request never changes a message that an earlier request carried. Models with preserved
// thinking reject (or lose the thinking of) requests whose earlier messages changed, and the prompt cache only hits on a
// byte-identical prefix. The laws and state block is therefore added to the history once, with the events that start a
// step (see ai_api_brain_chain.dm), and stays there. Tool definitions, the system prompt and effort never change either.
//
// Cache breakpoints: one on the compaction block, one on the end of the previous request (an entry that exists, so the
// request reads up to there) and one on the end of this request (so the next request reads everything and only its own
// new messages are written). The fourth is on the system prompt, so tools and system survive a compaction.

/// Sends the current history to the model as part of a turn.
/datum/ai_api_brain/proc/send_turn_request()
	refresh_tools()
	offer_tools()
	last_request_time = REALTIMEOFDAY
	var/message_count = length(history)
	var/list/body = build_request_body(message_count, list(message_count, last_sent_count))
	var/datum/callback/on_complete = CALLBACK(src, PROC_REF(on_turn_response))
	pending_request = SSai_api.send_request(body, on_complete, source_name, FALSE, get_beta_headers())
	if(!pending_request)
		end_turn()
		return
	note_request_sent()

/// Remembers how much history the request that was just queued carries.
/datum/ai_api_brain/proc/note_request_sent()
	if(last_sent_count == length(history))
		return
	prior_sent_count = last_sent_count
	last_sent_count = length(history)

/// Returns a request body with the first message_count history messages. A breakpoint goes on the last block of each count in breakpoint_counts.
/datum/ai_api_brain/proc/build_request_body(message_count, list/breakpoint_counts)
	var/list/body = list(
		"model" = get_model(),
		"tools" = tool_definitions,
		"system" = build_system_blocks(),
		"messages" = build_messages(message_count, breakpoint_counts),
		"thinking" = get_thinking_config(),
	)
	var/effort = get_effort()
	if(length(effort))
		body["output_config"] = list("effort" = effort)
	return body

/// Returns the system prompt as one text block with its own breakpoint, so tools and system stay cached when compaction replaces the history.
/datum/ai_api_brain/proc/build_system_blocks()
	return list(list("type" = "text", "text" = get_system_prompt(), "cache_control" = SSai_api.get_cache_control()))

/// Returns the thinking setting of every request: adaptive thinking, with the reasoning summary returned so it can be logged.
/datum/ai_api_brain/proc/get_thinking_config()
	return list("type" = AI_API_THINKING_TYPE, "display" = AI_API_THINKING_DISPLAY)

/// Returns the beta headers the request needs: compaction when a block is or may be in it, and inline tools when tools are deferred.
/datum/ai_api_brain/proc/get_beta_headers(compacting = FALSE)
	var/list/headers = list()
	if(compacting || compaction_block)
		headers += AI_API_BETA_COMPACTION
	if(defer_tools)
		headers += AI_API_BETA_INLINE_TOOLS
	return length(headers) ? headers : null

/// Returns the compaction block, then the first message_count history messages. At most three breakpoints are added.
/datum/ai_api_brain/proc/build_messages(message_count, list/breakpoint_counts)
	var/list/messages = list()
	if(compaction_block)
		var/list/block = compaction_block.Copy()
		block["cache_control"] = SSai_api.get_cache_control()
		messages += list(list("role" = "assistant", "content" = list(block)))
	for(var/i in 1 to min(message_count, length(history)))
		var/list/message = history[i]
		if((i in breakpoint_counts) && i > 1 && message["role"] == "system")
			// A tool offer message is not documented to take cache_control: the breakpoint goes on the user message before it.
			messages[length(messages)] = with_cache_breakpoint(history[i - 1])
		else if(i in breakpoint_counts)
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
