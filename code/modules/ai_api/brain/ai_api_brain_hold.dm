// Fire-and-forget: a response whose tool calls all tell the model nothing new (say_radio, set_reminder, a door that opened)
// does not need an answer at once. The results are kept and go out with the next wave, at most AI_API_FIRE_AND_FORGET_MAX_HOLD later,
// instead of a request whose only reply would be "done". The history ends on the assistant's tool_use meanwhile, and the held
// results open the next user message, so every tool_use still has its tool_result, in order.

/datum/ai_api_brain
	/// The tool_result blocks of a response that were held back, in order. Empty when nothing is held.
	var/list/held_results = list()
	/// REALTIMEOFDAY when the results were held.
	var/held_since = 0

/// Returns TRUE if every call of the response was a no-info call that worked, and nothing else is ready to be sent along.
/datum/ai_api_brain/proc/should_hold_results(list/content, list/results)
	if(!can_act() || is_gather_done())
		return FALSE
	var/calls = 0
	for(var/list/block in content)
		if(block["type"] != "tool_use")
			continue
		calls++
		if(!is_no_info_call(block, results))
			return FALSE
	return calls > 0

/// Returns TRUE if the tool_use block called a no-info tool and the result it got was not an error.
/datum/ai_api_brain/proc/is_no_info_call(list/block, list/results)
	var/tool_name = block["name"]
	if(!istext(tool_name))
		return FALSE
	var/datum/ai_api_tool/tool = tools_by_name[tool_name]
	if(!tool?.is_fire_and_forget(block["input"]) && !(tool_name in AI_API_NO_INFO_TOOL_NAMES))
		return FALSE
	for(var/list/result_block in results)
		if(result_block["tool_use_id"] == block["id"])
			return !result_block["is_error"]
	return FALSE

/// Keeps the results to send with the next wave, and leaves the turn: nothing is sent until something is ready.
/datum/ai_api_brain/proc/hold_results(list/results)
	held_results = results
	held_since = REALTIMEOFDAY
	in_turn = FALSE

/// Returns the held results and forgets them.
/datum/ai_api_brain/proc/take_held_results()
	var/list/taken = held_results
	held_results = list()
	return taken

/// Sends the held results, with the events that are waiting, as the next request of the turn they came from.
/datum/ai_api_brain/proc/resume_held_turn()
	var/limit_reached = tool_iterations >= get_max_tool_iterations()
	history += list(build_chain_message(take_held_results(), limit_reached))
	if(limit_reached)
		wrapping_up = TRUE
		SSai_api.log_activity(source_name, AI_API_ACTIVITY_ERROR, "The tool iteration limit ([get_max_tool_iterations()]) was reached, telling the model to wrap up.")
	in_turn = TRUE
	continue_turn()
