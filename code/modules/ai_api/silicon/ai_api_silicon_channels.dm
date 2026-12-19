/// Returns an assoc list of the channel names the silicon can speak on (Binary included, which needs no radio), mapped to the say prefix that selects them.
/datum/ai_api_brain/silicon/proc/get_channel_keys()
	var/list/channel_keys = list(RADIO_CHANNEL_COMMON = AI_API_SILICON_COMMON_KEY)
	var/mob/living/silicon/silicon_pawn = pawn
	channel_keys[AI_API_BINARY_CHANNEL] = AI_API_BINARY_SAY_PREFIX
	var/obj/item/radio/silicon_radio = silicon_pawn?.radio
	if(!silicon_radio)
		return channel_keys
	for(var/channel_name in silicon_radio.channels)
		var/key = find_channel_key(channel_name)
		if(key)
			channel_keys[channel_name] = "[AI_API_SILICON_CHANNEL_PREFIX][key]"
	return channel_keys

/// Returns the single character that selects the named channel, or null if it has none.
/datum/ai_api_brain/silicon/proc/find_channel_key(channel_name)
	for(var/key in GLOB.department_radio_keys)
		if(GLOB.department_radio_keys[key] == channel_name && length(key) == 1 && text2ascii(key) < 128)
			return key
	return null

/// Returns the channel names the AI can speak on.
/datum/ai_api_brain/silicon/proc/get_channel_names()
	return assoc_to_keys(get_channel_keys())

/// Says one line over the channel selected by the given say prefix. Does nothing if the AI can no longer act.
/datum/ai_api_brain/silicon/proc/say_line(channel_key, text)
	if(!can_act())
		return
	pawn.say("[channel_key] [text]", ignore_spam = TRUE)
	note_addressed_people(text)
