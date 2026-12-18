/// Lets the AI speak through its active holopad hologram.
/datum/ai_api_tool/silicon_speech/say_holopad
	name = "say_holopad"
	description = "Say something through your holopad hologram, so people near the pad hear you. Fails if you have no active hologram."

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/say_holopad/build_input_schema()
	return make_schema(list("message" = text_property("What to say.", MAX_MESSAGE_LEN)), list("message"))

/datum/ai_api_tool/silicon_speech/say_holopad/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_brain/ai/ai_brain = get_ai_brain(brain)
	if(!ai_brain)
		return error("You have no AI body to speak with.")
	var/message = clean_message(get_text_arg(input, "message", MAX_MESSAGE_LEN))
	if(!length(message))
		return error("The message is missing, empty or longer than [MAX_MESSAGE_LEN] characters.")
	var/mob/living/silicon/ai/ai = ai_brain.pawn
	var/problem = get_speech_problem(ai)
	if(!problem && !(ai.current_holopad && ai.current_holopad.masters[ai]))
		problem = "You have no active holopad hologram."
	if(!problem && CHAT_FILTER_CHECK(message))
		problem = "Your message contains forbidden words."
	if(problem)
		return error(problem)
	ai.holopad_talk(message)
	log_say(ai_brain, "holopad", message)
	return success("Said through the holopad.")
