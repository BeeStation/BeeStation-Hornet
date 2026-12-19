// Joining new events to the tool chain that is already running.
//
// Events that arrive while a request is in flight or a tool runs are queued. When the response comes back, they ride in
// the user message that answers its tool calls, as text blocks AFTER the last tool_result (never inside one: the model
// can mistake text inside a tool_result for a prompt injection). The laws and state block follows them, so it is only
// sent when something new starts a step, not after every tool result. A message that was sent is never changed.

/// Returns the user message for the next request of a chain: the tool results, then queued events and state, then the limit notice.
/datum/ai_api_brain/proc/build_chain_message(list/results, limit_reached = FALSE)
	var/list/blocks = results.Copy()
	blocks += build_chain_blocks()
	if(limit_reached)
		blocks += list(make_text_block(get_limit_notice()))
	return list("role" = "user", "content" = blocks)

/// Returns the text blocks that tell the model what happened since its last request: events, then laws and state. Empty if nothing happened.
/datum/ai_api_brain/proc/build_chain_blocks()
	queue_feedback_event()
	if(!length(events))
		return list()
	var/list/blocks = build_event_blocks()
	var/trailing = get_trailing_context()
	if(length(trailing))
		blocks += list(make_text_block(trailing))
	return blocks

/// Returns TRUE if events are waiting to be told to the model.
/datum/ai_api_brain/proc/has_waiting_events()
	return length(events) > 0

/// Returns the most requests one turn may make, from the config.
/datum/ai_api_brain/proc/get_max_tool_iterations()
	return CONFIG_GET(number/ai_api_max_tool_iterations)

/// Returns the text that tells the model the limit was reached and it should wrap up.
/datum/ai_api_brain/proc/get_limit_notice()
	return "Tool call limit reached: you have made [tool_iterations] tool-using requests in this run. \
		This is your final request of the run and further tool calls will not be executed. \
		Wrap up: say what you finished, what is still unfinished and what you would do next, and stop calling tools."

/// Starts the next turn without waiting for the poll interval, for events that arrived while the last one ran.
/datum/ai_api_brain/proc/start_next_turn()
	history += list(build_event_message())
	tool_iterations = 0
	wrapping_up = FALSE
	send_turn_request()
