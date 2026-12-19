// Handling responses and running the tool loop.

/// Callback for a turn request.
/datum/ai_api_brain/proc/on_turn_response(datum/ai_api_request/request)
	if(request != pending_request)
		return
	pending_request = null
	if(request.error)
		if(inline_tools_refused(request))
			fall_back_to_plain_tools()
			send_turn_request()
			return
		handle_request_failure(request.error)
		return
	consecutive_failures = 0
	note_usage(request.usage)
	// Tools may sleep (pathfinding, do_after, interface handlers), and this callback runs inside the subsystem's fire.
	// The brain stays in_turn until process_response() ends or continues the turn, so no other turn can start meanwhile.
	INVOKE_ASYNC(src, PROC_REF(process_response), request.response)

/// Stores the total token count of a response, which decides when to compact.
/datum/ai_api_brain/proc/note_usage(list/usage)
	var/datum/ai_api_pricing/pricing = SSai_api.pricing
	last_total_tokens = pricing.count_tokens(usage, "input_tokens") + pricing.count_tokens(usage, "output_tokens") \
		+ pricing.count_tokens(usage, "cache_read_input_tokens") + pricing.count_tokens(usage, "cache_creation_input_tokens")

/// Appends the assistant's reply, runs its tool calls, and either continues the turn or ends it.
/datum/ai_api_brain/proc/process_response(list/response)
	var/list/content = response["content"]
	if(!islist(content))
		handle_request_failure("the response had no content")
		return
	if(length(content))
		history += list(list("role" = "assistant", "content" = content))
	log_text_blocks(content)
	var/stop_reason = response["stop_reason"]
	var/wants_tools = stop_reason == AI_API_STOP_TOOL_USE
	var/continuing = wants_tools || stop_reason == AI_API_STOP_PAUSE_TURN
	var/limit_reached = continuing && tool_iterations >= get_max_tool_iterations()
	if(continuing && wrapping_up)
		SSai_api.log_activity(source_name, AI_API_ACTIVITY_ERROR, "The model kept calling tools after the iteration limit notice, ending the turn.")
		continuing = FALSE
	else if(limit_reached && !wants_tools)
		continuing = FALSE // A pause_turn has no tool results to attach the notice to.
	var/execute = continuing && wants_tools && can_act()
	var/list/results = build_tool_results(content, execute)
	if(QDELETED(src))
		return // Detached while a tool slept.
	if(!in_turn)
		add_results_message(results)
		return
	if(execute && length(results))
		if(!limit_reached && should_hold_results(content, results))
			hold_results(results)
			return
		history += list(build_chain_message(results, limit_reached))
		if(limit_reached)
			wrapping_up = TRUE
			SSai_api.log_activity(source_name, AI_API_ACTIVITY_ERROR, "The tool iteration limit ([get_max_tool_iterations()]) was reached, telling the model to wrap up.")
		continue_turn()
		return
	add_results_message(results)
	if(continuing && !wants_tools && can_act())
		continue_turn() // pause_turn: the same turn carries on.
		return
	if(stop_reason == AI_API_STOP_MAX_TOKENS || stop_reason == AI_API_STOP_REFUSAL)
		SSai_api.log_activity(source_name, AI_API_ACTIVITY_ERROR, "The response ended with stop reason [stop_reason].")
	if(can_act() && has_waiting_events() && is_gather_done() && is_wave_open() && !needs_compaction())
		start_next_turn() // Events that are ready arrived meanwhile: no need to wait for the poll interval.
		return
	end_turn()

/// Adds a user message holding tool results, if there are any, so every tool_use has its tool_result.
/datum/ai_api_brain/proc/add_results_message(list/results)
	if(length(results))
		history += list(list("role" = "user", "content" = results))

/// Sends the next request of the turn.
/datum/ai_api_brain/proc/continue_turn()
	tool_iterations++
	send_turn_request()

/// Finishes the turn. The next one starts when there are events again.
/datum/ai_api_brain/proc/end_turn()
	drop_dangling_tool_message()
	in_turn = FALSE
	tool_iterations = 0
	wrapping_up = FALSE
	compaction_cooldown = max(0, compaction_cooldown - 1)

/// Logs every text block the model wrote, and the summary of every thinking block. Both go only to the activity log.
/datum/ai_api_brain/proc/log_text_blocks(list/content)
	for(var/list/block in content)
		if(block["type"] == "text")
			SSai_api.log_activity(source_name, AI_API_ACTIVITY_MODEL_TEXT, block["text"])
		else if(block["type"] == "thinking" && length(block["thinking"]))
			SSai_api.log_activity(source_name, AI_API_ACTIVITY_THINKING, copytext("[block["thinking"]]", 1, AI_API_MAX_LOGGED_THINKING + 1))

/// Returns a tool_result block for every tool_use block. Tools are only run if execute is TRUE, otherwise each gets an error.
/datum/ai_api_brain/proc/build_tool_results(list/content, execute)
	var/list/results = list()
	for(var/list/block in content)
		if(block["type"] != "tool_use")
			continue
		var/datum/ai_api_tool_result/result = execute ? run_tool(block) : new /datum/ai_api_tool_result("The tool was not run because the turn had to end.", TRUE)
		if(execute)
			log_tool_result(block["name"], result)
		results += list(make_tool_result_block(block["id"], result))
	return results

/// Runs one tool_use block. A runtime inside the tool becomes an error result.
/datum/ai_api_brain/proc/run_tool(list/block)
	var/tool_name = block["name"]
	var/list/input = block["input"]
	if(!islist(input))
		input = list()
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_TOOL_CALL, "[tool_name] [copytext(json_encode(input), 1, AI_API_MAX_LOGGED_INPUT + 1)]")
	refresh_tools()
	var/datum/ai_api_tool/tool = istext(tool_name) ? tools_by_name[tool_name] : null
	if(!tool || !is_tool_available(tool_name))
		return new /datum/ai_api_tool_result(describe_missing_tool(tool_name), TRUE)
	var/datum/ai_api_tool_result/result
	begin_tool_feedback()
	try
		result = tool.execute(src, input)
		tool.add_usage_to_error(result)
	catch(var/exception/caught)
		SSai_api.log_activity(source_name, AI_API_ACTIVITY_ERROR, "Tool [tool_name] runtimed: [caught.name] ([caught.file]:[caught.line])")
		world.Error(caught) // Puts the runtime and its call stack in the runtime log, where the bug can be found.
		result = new /datum/ai_api_tool_result("[tool_name] failed because of a bug in the game, not because of your input. Calling it again the same way will fail again: use a different tool or approach, and tell an admin with admin_help if you are stuck.", TRUE)
	result ||= new /datum/ai_api_tool_result("The tool returned nothing.", TRUE)
	end_tool_feedback(result)
	return result

/// Logs what a tool returned, capped, with errors marked, so the activity log shows why a tool refused.
/datum/ai_api_brain/proc/log_tool_result(tool_name, datum/ai_api_tool_result/result)
	var/text = copytext(replacetext(ai_api_strip_control_chars(result.text), "\n", " / "), 1, AI_API_MAX_LOGGED_RESULT + 1)
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_TOOL_RESULT, "[tool_name] [result.is_error ? "ERROR" : "ok"]: [text]")

/// Returns the tool_result content block for a result.
/datum/ai_api_brain/proc/make_tool_result_block(tool_use_id, datum/ai_api_tool_result/result)
	var/list/block = list(
		"type" = "tool_result",
		"tool_use_id" = tool_use_id,
		"content" = fit_result_text(ai_api_strip_control_chars(result.text)) || "(no output)",
	)
	if(result.is_error)
		block["is_error"] = TRUE
	return block
