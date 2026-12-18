/// Lets the silicon speak on one of its radio channels.
/datum/ai_api_tool/silicon_speech/say_radio
	name = "say_radio"
	description = "Speak on one channel, a sentence or two. Binary reaches only silicons. Channels are listed in the context."

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/say_radio/build_input_schema()
	return make_schema(
		list(
			"channel" = text_property("Channel, e.g. Common, Command."),
			"message" = text_property("What to say.", MAX_MESSAGE_LEN),
		),
		list("channel", "message"),
	)

/datum/ai_api_tool/silicon_speech/say_radio/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_brain/silicon/silicon_brain = get_silicon_brain(brain)
	if(!silicon_brain)
		return error("You are not playing a silicon body, so you cannot use the radio.")
	var/list/channel_keys = silicon_brain.get_channel_keys()
	var/channel = get_choice_arg(input, "channel", assoc_to_keys(channel_keys))
	if(!channel)
		return error("No radio channel named [echo_text(input?["channel"])] (names must match exactly). Channels you can use: [english_list(assoc_to_keys(channel_keys))].")
	var/message = clean_message(get_text_arg(input, "message", MAX_MESSAGE_LEN))
	if(!length(message))
		return error("Nothing was said: [describe_text_arg_problem(input, "message", MAX_MESSAGE_LEN)] Leading channel or language prefix characters are stripped, so the message must have words after them.")
	var/mob/living/silicon/speaker = silicon_brain.pawn
	var/problem = get_speech_problem(speaker)
	if(!problem && channel != AI_API_BINARY_CHANNEL)
		problem = get_radio_problem(speaker)
	if(!problem && CHAT_FILTER_CHECK(message))
		problem = "Nothing was said: your message contains words the server filters. Reword it without them."
	if(problem)
		return error(problem)
	speaker.say("[channel_keys[channel]] [message]")
	log_say(silicon_brain, "radio ([channel])", message)
	return success("Said on [channel].")
