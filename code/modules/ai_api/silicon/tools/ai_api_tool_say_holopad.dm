/// Lets the AI speak through its active holopad hologram.
/datum/ai_api_tool/silicon_speech/say_holopad
	name = "say_holopad"
	description = "Speak through your holopad hologram. Fails without an active hologram."

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/say_holopad/build_input_schema()
	return make_schema(list("message" = text_property("What to say.", MAX_MESSAGE_LEN)), list("message"))

/datum/ai_api_tool/silicon_speech/say_holopad/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/ai/ai_brain = get_ai_brain(brain)
	if(!ai_brain)
		return error("This tool only works while you are playing the station AI, which you are not.")
	var/message = clean_message(get_text_arg(input, "message", MAX_MESSAGE_LEN))
	if(!length(message))
		return error("Nothing was said: [describe_text_arg_problem(input, "message", MAX_MESSAGE_LEN)] Leading channel or language prefix characters are stripped, so the message must have words after them.")
	var/mob/living/silicon/ai/ai = ai_brain.pawn
	var/problem = get_speech_problem(ai)
	if(!problem && !(ai.current_holopad && ai.current_holopad.masters[ai]))
		problem = "You have no active holopad hologram. Project yourself onto a holopad first, or use say_radio instead."
	if(!problem && CHAT_FILTER_CHECK(message))
		problem = "Nothing was said: your message contains words the server filters. Reword it without them."
	if(problem)
		return error(problem)
	ai.holopad_talk(message)
	ai_brain.note_addressed_people(message)
	log_say(ai_brain, "holopad", message)
	return success("Said through the holopad.")
