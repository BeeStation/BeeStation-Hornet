/// Lets the silicon see and change whose radio it hears at once.
/datum/ai_api_tool/silicon_speech/listeners
	name = "listeners"
	description = "List, add or drop active listeners: people whose radio you hear at once. People you talk to or who mention you join for 3 minutes."
	fire_and_forget = TRUE

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/listeners/build_input_schema()
	return make_schema(
		list(
			"action" = choice_property("What to do.", AI_API_LISTENERS_ACTIONS),
			"name" = text_property("Person's name, for add and drop.", AI_API_MAX_LISTENER_NAME_LENGTH),
		),
		list("action"),
	)

/datum/ai_api_tool/silicon_speech/listeners/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/silicon/silicon_brain = get_silicon_brain(brain)
	if(!silicon_brain)
		return error("You are not playing a silicon body, so you hear no radio.")
	var/action = get_choice_arg(input, "action", AI_API_LISTENERS_ACTIONS)
	if(!action)
		return error("action must be one of [english_list(AI_API_LISTENERS_ACTIONS)], not [echo_text(input?["action"])].")
	if(action == "list")
		return success(describe_listeners(silicon_brain))
	var/name = get_text_arg(input, "name", AI_API_MAX_LISTENER_NAME_LENGTH)
	if(!name)
		return error("name is missing, empty or longer than [AI_API_MAX_LISTENER_NAME_LENGTH] characters. Give the person's name, as it shows on the radio.")
	if(action == "drop")
		return silicon_brain.drop_listener(name) ? success("Dropped [echo_text(name)]. [describe_listeners(silicon_brain)]") : error("[echo_text(name)] is not an active listener. [describe_listeners(silicon_brain)]")
	if(!silicon_brain.add_listener(name))
		return error("Could not add [echo_text(name)]: at most [AI_API_MAX_LISTENERS] listeners. Drop one first. [describe_listeners(silicon_brain)]")
	return success("Added [echo_text(name)]. [describe_listeners(silicon_brain)]")

/// Returns the current listeners as a sentence.
/datum/ai_api_tool/silicon_speech/listeners/proc/describe_listeners(datum/ai_api_brain/silicon/silicon_brain)
	var/list/lines = silicon_brain.get_listener_lines()
	return length(lines) ? "Active listeners: [english_list(lines)]." : "No active listeners."
