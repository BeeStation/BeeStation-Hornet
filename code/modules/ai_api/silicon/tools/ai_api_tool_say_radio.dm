/// Lets the AI speak on one of its radio channels.
/datum/ai_api_tool/silicon_speech/say_radio
	name = "say_radio"
	description = "Say something over the radio on one channel. Keep it to a sentence or two. The channel must be one your radio has; the list is in the context block."

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/say_radio/build_input_schema()
	return make_schema(
		list(
			"channel" = text_property("Radio channel name, for example Common, Command or Security."),
			"message" = text_property("What to say.", MAX_MESSAGE_LEN),
		),
		list("channel", "message"),
	)

/datum/ai_api_tool/silicon_speech/say_radio/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_brain/ai/ai_brain = get_ai_brain(brain)
	if(!ai_brain)
		return error("You have no AI body to speak with.")
	var/list/channel_keys = ai_brain.get_channel_keys()
	var/channel = get_choice_arg(input, "channel", assoc_to_keys(channel_keys))
	if(!channel)
		return error("Unknown channel \"[input?["channel"]]\". Available channels: [english_list(assoc_to_keys(channel_keys))].")
	var/message = clean_message(get_text_arg(input, "message", MAX_MESSAGE_LEN))
	if(!length(message))
		return error("The message is missing, empty or longer than [MAX_MESSAGE_LEN] characters.")
	var/mob/living/silicon/ai/ai = ai_brain.pawn
	var/problem = get_speech_problem(ai)
	if(!problem && !ai.radio_enabled)
		problem = "Your radio transmitter is offline."
	if(!problem && CHAT_FILTER_CHECK(message))
		problem = "Your message contains forbidden words."
	if(problem)
		return error(problem)
	ai.say("[channel_keys[channel]] [message]")
	log_say(ai_brain, "radio ([channel])", message)
	return success("Said on [channel].")
