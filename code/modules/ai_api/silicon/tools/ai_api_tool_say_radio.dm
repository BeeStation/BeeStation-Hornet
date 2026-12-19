/// Lets the silicon speak on one or more of its radio channels.
/datum/ai_api_tool/silicon_speech/say_radio
	name = "say_radio"
	description = "Speak on a channel, plus any in channels, a sentence or two. Binary reaches only silicons: set to a name or all. Channels are in the context."
	fire_and_forget = TRUE

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/say_radio/build_input_schema()
	return make_schema(
		list(
			"channel" = text_property("Channel, e.g. Common, Command."),
			"message" = text_property("What to say.", MAX_MESSAGE_LEN),
			"channels" = list("type" = "array", "items" = list("type" = "string"), "description" = "More channels for the same message."),
			"to" = text_property("Binary only: a silicon's name, or all (default)."),
			"important" = list("type" = "boolean", "description" = "Binary only: the AI hears it at once."),
		),
		list("channel", "message"),
	)

/datum/ai_api_tool/silicon_speech/say_radio/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_brain/silicon/silicon_brain = get_silicon_brain(brain)
	if(!silicon_brain)
		return error("You are not playing a silicon body, so you cannot use the radio.")
	var/list/channel_keys = silicon_brain.get_channel_keys()
	var/list/channels = get_channels(input, channel_keys)
	if(!length(channels))
		return error("No radio channel named [echo_text(input?["channel"])] (names must match exactly, and every entry of channels must be a name too). Channels you can use: [english_list(assoc_to_keys(channel_keys))].")
	var/message = clean_message(get_text_arg(input, "message", MAX_MESSAGE_LEN))
	if(!length(message))
		return error("Nothing was said: [describe_text_arg_problem(input, "message", MAX_MESSAGE_LEN)] Leading channel or language prefix characters are stripped, so the message must have words after them.")
	var/datum/ai_api_binary_route/route = (AI_API_BINARY_CHANNEL in channels) ? build_route(silicon_brain, input) : null
	if(istext(route))
		return error(route)
	var/mob/living/silicon/speaker = silicon_brain.pawn
	var/problem = get_speech_problem(speaker)
	if(!problem && length(channels - AI_API_BINARY_CHANNEL))
		problem = get_radio_problem(speaker)
	if(!problem && CHAT_FILTER_CHECK(message))
		problem = "Nothing was said: your message contains words the server filters. Reword it without them."
	if(problem)
		return error(problem)
	for(var/channel in channels)
		say_on_channel(speaker, channel, channel_keys[channel], message, route)
	silicon_brain.note_addressed_people(message)
	log_say(silicon_brain, "radio ([english_list(channels)])", message)
	return success("Said on [english_list(channels)].")

/// Returns the channels named by channel and channels, without repeats, or an empty list if any name is not a channel the silicon has.
/datum/ai_api_tool/silicon_speech/say_radio/proc/get_channels(list/input, list/channel_keys)
	var/list/names = list()
	var/first = get_choice_arg(input, "channel", assoc_to_keys(channel_keys))
	if(!first)
		return list()
	names += first
	var/more = input["channels"]
	if(isnull(more))
		return names
	if(!islist(more))
		return list()
	for(var/extra in more)
		if(!istext(extra) || !(extra in channel_keys))
			return list()
		names |= extra
	return names

/// Returns the route of a binary line from the to and important arguments, or the text of the problem with them.
/datum/ai_api_tool/silicon_speech/say_radio/proc/build_route(datum/ai_api_brain/silicon/silicon_brain, list/input)
	var/important = get_bool_arg(input, "important", FALSE)
	if(isnull(important))
		return describe_bool_arg_problem(input, "important")
	var/target = AI_API_BINARY_TARGET_ALL
	if(!isnull(input["to"]))
		var/list/names = get_binary_target_names(silicon_brain.pawn)
		target = get_text_arg(input, "to", AI_API_SILICON_MAX_NAME_LENGTH)
		var/match = target ? ai_api_find_name(names, target) : null
		if(!match)
			return "No silicon named [echo_text(input["to"])] to send binary to. Use all or one of: [english_list(names)]."
		target = match
	return new /datum/ai_api_binary_route(silicon_brain.pawn, target, important)

/// Returns the names a binary line can be addressed to: every other AI and cyborg, then all.
/datum/ai_api_tool/silicon_speech/say_radio/proc/get_binary_target_names(mob/living/silicon/speaker)
	var/list/names = list(AI_API_BINARY_TARGET_ALL)
	for(var/mob/living/silicon/silicon as anything in GLOB.silicon_mobs)
		if(silicon != speaker && (isAI(silicon) || iscyborg(silicon)))
			names += silicon.real_name
	return names

/// Says the message on the channel. A binary line goes through its route, so only the brains it is for are woken.
/datum/ai_api_tool/silicon_speech/say_radio/proc/say_on_channel(mob/living/silicon/speaker, channel, channel_key, message, datum/ai_api_binary_route/route)
	if(channel == AI_API_BINARY_CHANNEL && route)
		ai_api_say_binary(speaker, message, route)
		return
	speaker.say("[channel_key] [message]", ignore_spam = TRUE)

/// Returns the entry of names that matches the text, ignoring case, or null.
/proc/ai_api_find_name(list/names, text)
	var/key = ai_api_binary_name_key(text)
	for(var/name in names)
		if(ai_api_binary_name_key(name) == key)
			return name
	return null
