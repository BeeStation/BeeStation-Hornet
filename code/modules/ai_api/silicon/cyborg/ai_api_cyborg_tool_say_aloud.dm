/// Lets a cyborg speak out loud to whoever is nearby, without using the radio.
/datum/ai_api_tool/silicon_speech/say_aloud
	name = "say_aloud"
	description = "Say something out loud, heard by people nearby. Not heard over the radio. Keep it to a sentence."

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/say_aloud/build_input_schema()
	return make_schema(list("message" = text_property("What to say.", MAX_MESSAGE_LEN)), list("message"))

/datum/ai_api_tool/silicon_speech/say_aloud/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/silicon/silicon_brain = get_silicon_brain(brain)
	if(!silicon_brain)
		return error("You are not playing a silicon body, so you cannot speak aloud.")
	var/mob/living/silicon/speaker = silicon_brain.pawn
	var/mob/living/silicon/robot/borg = speaker
	if(istype(borg) && (!borg.cell || borg.cell.charge <= 0))
		return error(AI_API_BORG_NO_CHARGE_TEXT)
	var/message = clean_message(get_text_arg(input, "message", MAX_MESSAGE_LEN))
	if(!length(message))
		return error("Nothing was said: the \"message\" argument is missing, empty or longer than [MAX_MESSAGE_LEN] characters. Give a short sentence.")
	var/problem = get_speech_problem(speaker)
	if(!problem && CHAT_FILTER_CHECK(message))
		problem = "Nothing was said: your message contains words the server filters. Reword it without them."
	if(problem)
		return error(problem)
	speaker.say(message)
	silicon_brain.note_addressed_people(message)
	log_say(silicon_brain, "aloud", message)
	return success("Said aloud.")
