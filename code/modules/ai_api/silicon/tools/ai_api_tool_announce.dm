/// Lets the AI make a station-wide announcement, with the same cooldown as a player AI.
/datum/ai_api_tool/silicon_speech/announce
	name = "announce"
	description = "Make a station-wide announcement. It has a long cooldown shared with all AI announcements, so use it rarely. For ordinary speech use say_radio."

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/announce/build_input_schema()
	return make_schema(list("message" = text_property("The announcement text.", MAX_MESSAGE_LEN)), list("message"))

/datum/ai_api_tool/silicon_speech/announce/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_brain/ai/ai_brain = get_ai_brain(brain)
	if(!ai_brain)
		return error("You have no AI body to speak with.")
	var/message = clean_message(get_text_arg(input, "message", MAX_MESSAGE_LEN))
	if(!length(message))
		return error("The message is missing, empty or longer than [MAX_MESSAGE_LEN] characters.")
	var/mob/living/silicon/ai/ai = ai_brain.pawn
	if(!SScommunications.can_announce(ai, TRUE))
		return error("Announcements are on cooldown. Try again in [DisplayTimeText(COOLDOWN_TIMELEFT(SScommunications, silicon_message_cooldown))].")
	var/problem = get_speech_problem(ai)
	if(!problem && CHAT_FILTER_CHECK(message))
		problem = "Your message contains forbidden words."
	if(problem)
		return error(problem)
	if(!ai.try_speak(message))
		return error("You cannot speak right now.")
	SScommunications.make_announcement(ai, TRUE, html_encode(message))
	deadchat_broadcast(" made a priority announcement from [span_name("[get_area_name(ai, TRUE)]")].", span_name("[ai.real_name]"), ai, message_type = DEADCHAT_ANNOUNCEMENT)
	log_say(ai_brain, "announcement", message)
	return success("Announcement made.")
