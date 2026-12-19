/// The bit of a radio channel's value that means it is listened to. Mirrors radio.dm's file-local FREQ_LISTENING.
#define RADIO_CHANNEL_LISTENING_BIT (1<<0)

/// Turns the AI's own radio channels on or off, as the transceiver settings window does.
/datum/ai_api_tool/awareness/control/radio_settings
	name = "radio_settings"
	description = "Turn a radio channel on or off. Omit channel to see each state."

/datum/ai_api_tool/awareness/control/radio_settings/build_input_schema()
	return make_schema(list(
		"channel" = text_property("Channel name, e.g. Command.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"enabled" = list("type" = "boolean", "description" = "TRUE listens, FALSE stops."),
	))

/datum/ai_api_tool/awareness/control/radio_settings/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/obj/item/radio/radio = ai.radio
	if(!radio)
		return error("You have no radio.")
	var/problem = get_problem(ai, FALSE)
	if(problem)
		return error(problem)
	var/list/channel_names = assoc_to_keys(radio.channels)
	var/channel = get_choice_arg(input, "channel", channel_names)
	if(!channel)
		if(input?["channel"])
			return error("\"channel\" is not one of your channels. Use one of: [english_list(channel_names)], or leave it out to list their states.")
		return success(describe_channels(ai, radio))
	var/enabled = get_bool_arg(input, "enabled")
	if(isnull(enabled))
		return error("[describe_bool_arg_problem(input, "enabled")] Set it to true to listen on [channel] or false to stop.")
	if(is_listening(ai, radio, channel) != !!enabled)
		// Same flip as the radio's "channel" interface action, which has no checks of its own.
		radio.channels[channel] ^= RADIO_CHANNEL_LISTENING_BIT
	if(is_listening(ai, radio, channel) != !!enabled)
		return error("The [channel] channel did not change. Call radio_settings without arguments to see its state.")
	return success("[channel] is now [enabled ? "on" : "off"].")

/// Returns the on or off state of every channel of the radio.
/datum/ai_api_tool/awareness/control/radio_settings/proc/describe_channels(mob/living/silicon/ai/ai, obj/item/radio/radio)
	var/list/states = list()
	for(var/channel in radio.channels)
		states += "[channel] [is_listening(ai, radio, channel) ? "on" : "off"]"
	return length(states) ? "Channels: [states.Join(", ")]." : "Your radio has no channels."

/// Returns whether the radio listens on the channel, as the settings window shows it.
/datum/ai_api_tool/awareness/control/radio_settings/proc/is_listening(mob/living/silicon/ai/ai, obj/item/radio/radio, channel)
	var/list/data = radio.ui_data(ai)
	var/list/states = data?["channels"]
	return !!states?[channel]
#undef RADIO_CHANNEL_LISTENING_BIT
