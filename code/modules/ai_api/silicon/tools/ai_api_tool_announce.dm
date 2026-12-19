/// Lets the AI make a station-wide announcement, with the same cooldown as a player AI.
/datum/ai_api_tool/silicon_speech/announce
	name = "announce"
	description = "Station-wide announcement. Long shared cooldown: rare use. Ordinary speech: say_radio."

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/announce/build_input_schema()
	return make_schema(list("message" = text_property("Announcement text.", MAX_MESSAGE_LEN)), list("message"))

/datum/ai_api_tool/silicon_speech/announce/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/ai/ai_brain = get_ai_brain(brain)
	if(!ai_brain)
		return error("This tool only works while you are playing the station AI, which you are not.")
	var/message = clean_message(get_text_arg(input, "message", MAX_MESSAGE_LEN))
	if(!length(message))
		return error("Nothing was said: [describe_text_arg_problem(input, "message", MAX_MESSAGE_LEN)] Leading channel or language prefix characters are stripped, so the message must have words after them.")
	var/mob/living/silicon/ai/ai = ai_brain.pawn
	if(!SScommunications.can_announce(ai, TRUE))
		return error("Announcements are on cooldown. Try again in [DisplayTimeText(COOLDOWN_TIMELEFT(SScommunications, silicon_message_cooldown))].")
	var/problem = get_speech_problem(ai)
	if(!problem && CHAT_FILTER_CHECK(message))
		problem = "Nothing was announced: your message contains words the server filters. Reword it without them."
	if(problem)
		return error(problem)
	if(!ai.try_speak(message))
		return error("The announcement was blocked: you cannot speak right now (check your laws and status).")
	SScommunications.make_announcement(ai, TRUE, html_encode(message))
	ai_brain.note_addressed_people(message)
	deadchat_broadcast(" made a priority announcement from [span_name("[get_area_name(ai, TRUE)]")].", span_name("[ai.real_name]"), ai, message_type = DEADCHAT_ANNOUNCEMENT)
	log_say(ai_brain, "announcement", message)
	return success("Announcement made.")
