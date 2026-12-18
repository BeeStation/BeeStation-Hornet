// Handling responses and running the tool loop.

/// Callback for a turn request.
/datum/ai_api_brain/proc/on_turn_response(datum/ai_api_request/request)
	if(request != pending_request)
		return
	pending_request = null
	if(request.error)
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
	var/continuing = (stop_reason == AI_API_STOP_TOOL_USE || stop_reason == AI_API_STOP_PAUSE_TURN)
	if(continuing && tool_iterations >= AI_API_MAX_TOOL_ITERATIONS)
		SSai_api.log_activity(source_name, AI_API_ACTIVITY_ERROR, "The tool iteration limit ([AI_API_MAX_TOOL_ITERATIONS]) was reached, ending the turn.")
		continuing = FALSE
	var/list/results = build_tool_results(content, continuing && stop_reason == AI_API_STOP_TOOL_USE && can_act())
	if(QDELETED(src))
		return // Detached while a tool slept.
	if(length(results))
		history += list(list("role" = "user", "content" = results))
	if(!in_turn)
		return
	if(stop_reason == AI_API_STOP_TOOL_USE && !length(results))
		continuing = FALSE
	if(continuing && can_act())
		continue_turn()
		return
	if(stop_reason == AI_API_STOP_MAX_TOKENS || stop_reason == AI_API_STOP_REFUSAL)
		SSai_api.log_activity(source_name, AI_API_ACTIVITY_ERROR, "The response ended with stop reason [stop_reason].")
	end_turn()

/// Sends the next request of the turn.
/datum/ai_api_brain/proc/continue_turn()
	tool_iterations++
	send_turn_request()

/// Finishes the turn. The next one starts when there are events again.
/datum/ai_api_brain/proc/end_turn()
	in_turn = FALSE
	tool_iterations = 0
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
		results += list(make_tool_result_block(block["id"], result))
	return results

/// Runs one tool_use block. A runtime inside the tool becomes an error result.
/datum/ai_api_brain/proc/run_tool(list/block)
	var/tool_name = block["name"]
	var/list/input = block["input"]
	if(!islist(input))
		input = list()
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_TOOL_CALL, "[tool_name] [copytext(json_encode(input), 1, AI_API_MAX_LOGGED_INPUT + 1)]")
	var/datum/ai_api_tool/tool = istext(tool_name) ? tools_by_name[tool_name] : null
	if(!tool)
		return new /datum/ai_api_tool_result("Unknown tool.", TRUE)
	var/datum/ai_api_tool_result/result
	begin_tool_feedback()
	try
		result = tool.execute(src, input)
	catch(var/exception/caught)
		SSai_api.log_activity(source_name, AI_API_ACTIVITY_ERROR, "Tool [tool_name] runtimed: [caught.name] ([caught.file]:[caught.line])")
		world.Error(caught) // Puts the runtime and its call stack in the runtime log, where the bug can be found.
		result = new /datum/ai_api_tool_result("[tool_name] failed because of a bug in the game, not because of your input. Calling it again the same way will fail again: use a different tool or approach, and tell an admin with admin_help if you are stuck.", TRUE)
	result ||= new /datum/ai_api_tool_result("The tool returned nothing.", TRUE)
	end_tool_feedback(result)
	return result

/// Returns the tool_result content block for a result.
/datum/ai_api_brain/proc/make_tool_result_block(tool_use_id, datum/ai_api_tool_result/result)
	var/list/block = list(
		"type" = "tool_result",
		"tool_use_id" = tool_use_id,
		"content" = copytext(ai_api_strip_control_chars(result.text), 1, AI_API_MAX_TOOL_RESULT_LENGTH + 1) || "(no output)",
	)
	if(result.is_error)
		block["is_error"] = TRUE
	return block
