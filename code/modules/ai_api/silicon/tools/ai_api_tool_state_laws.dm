/// Lets the silicon state its laws over a channel, as a player AI does.
/datum/ai_api_tool/silicon_speech/state_laws
	name = "state_laws"
	description = "State your laws over a radio channel, one line each. You decide whether to include law 0."

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/state_laws/build_input_schema()
	return make_schema(
		list(
			"channel" = text_property("Radio channel."),
			"include_zeroth" = list("type" = "boolean", "description" = "State law 0 too. Default false: law 0 is often secret."),
		),
		list("channel"),
	)

/datum/ai_api_tool/silicon_speech/state_laws/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/silicon/silicon_brain = get_silicon_brain(brain)
	if(!silicon_brain)
		return error("You are not playing a silicon body, so you cannot state laws over the radio.")
	var/list/channel_keys = silicon_brain.get_channel_keys()
	var/channel = get_choice_arg(input, "channel", assoc_to_keys(channel_keys))
	if(!channel)
		return error("No radio channel named [echo_text(input?["channel"])] (names must match exactly). Channels you can use: [english_list(assoc_to_keys(channel_keys))].")
	var/mob/living/silicon/speaker = silicon_brain.pawn
	var/problem = get_speech_problem(speaker) || get_radio_problem(speaker)
	if(problem)
		return error(problem)
	var/include_zeroth = get_bool_arg(input, "include_zeroth", FALSE)
	if(isnull(include_zeroth))
		return error(describe_bool_arg_problem(input, "include_zeroth"))
	speaker.laws_sanity_check()
	var/list/lines = list("Current Active Laws:") + speaker.laws.get_law_list(include_zeroth = include_zeroth, show_numbers = TRUE, render_html = FALSE)
	for(var/i in 1 to min(length(lines), AI_API_SILICON_MAX_STATED_LINES))
		addtimer(CALLBACK(silicon_brain, TYPE_PROC_REF(/datum/ai_api_brain/silicon, say_line), channel_keys[channel], lines[i]), AI_API_SILICON_LAW_LINE_DELAY * (i - 1))
	log_say(silicon_brain, "radio ([channel]) laws", lines.Join(" | "))
	return success("Stating your laws on [channel] over the next [length(lines)] seconds.")
