/// Turns on or off listening through an intercom the AI's eye can see.
/datum/ai_api_tool/awareness/control/listen_intercom
	name = "listen_intercom"
	description = "Listen through an intercom in view of your eye, or stop. Stealth (the default) tunes the intercom to AI Private with its speaker off, so crew hear nothing on public channels and nothing from the intercom; cyborgs and other AIs on AI Private can still hear what its microphone picks up. With stealth false the microphone and speaker both switch on and the intercom keeps its frequency, so people on that frequency hear the room. Turning it off puts the intercom back as it was. Speech near it reaches you as events. Use list_listening to see what you listen to."

/datum/ai_api_tool/awareness/control/listen_intercom/build_input_schema()
	return make_schema(list(
		"intercom" = text_property("Name of the intercom: as shown by look when turning on, or as shown by list_listening when turning off.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"enabled" = list("type" = "boolean", "description" = "TRUE to start listening, FALSE to stop."),
		"stealth" = list("type" = "boolean", "description" = "Default true: tune to AI Private with the speaker off. False: microphone and speaker on, frequency unchanged. Only used when turning on."),
	), list("intercom", "enabled"))

/datum/ai_api_tool/awareness/control/listen_intercom/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error(missing_body_text)
	var/query = get_text_arg(input, "intercom", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("\"intercom\" is missing, empty or too long. Give the name of an intercom in view (see look), or one you listen to (see list_listening).")
	var/enabled = get_number_arg(input, "enabled", FALSE, TRUE)
	if(isnull(enabled))
		return error("\"enabled\" is missing or not a boolean. Set it to true to listen through the intercom or false to stop.")
	var/datum/ai_api_brain/ai/ai_brain = brain
	if(!enabled)
		return stop_listening(ai, ai_brain, query)
	var/stealth = !(isnum(input?["stealth"]) && !input["stealth"])
	return start_listening(ai, ai_brain, query, stealth)

/// Stops listening through the intercom that the query names, if there is one.
/datum/ai_api_tool/awareness/control/listen_intercom/proc/stop_listening(mob/living/silicon/ai/ai, datum/ai_api_brain/ai/brain, query)
	var/problem = get_problem(ai, FALSE)
	if(problem)
		return error(problem)
	var/list/labels = assoc_to_keys(brain.tapped_intercoms)
	var/list/matches = find_matches(labels, query)
	if(!length(labels))
		return error("You are not listening through any intercom, so there is nothing to turn off.")
	if(!length(matches))
		return error("You are not listening through an intercom called [echo_text(query)]. You listen through: [describe_candidates(labels)].")
	if(length(matches) > 1)
		return error("[echo_text(query)] matches several intercoms: [describe_candidates(matches)]. Use a longer name.")
	brain.untap_intercom(matches[1])
	return success("You stopped listening through [matches[1]].")

/// Starts listening through the visible intercom that the query names.
/datum/ai_api_tool/awareness/control/listen_intercom/proc/start_listening(mob/living/silicon/ai/ai, datum/ai_api_brain/ai/brain, query, stealth)
	var/problem = get_control_problem(ai)
	if(problem)
		return error(problem)
	var/obj/item/radio/intercom/intercom = find_visible(ai, /obj/item/radio/intercom, query, "intercom")
	if(istext(intercom))
		return error(intercom)
	var/existing = brain.get_tap_label(intercom)
	if(existing)
		return success("You already listen through [existing].")
	problem = get_intercom_problem(intercom, brain, stealth)
	if(problem)
		return error(problem)
	var/label = "[intercom.name] in [get_area_name(intercom, TRUE) || "an unknown area"]"
	while(brain.tapped_intercoms?[label])
		label = "[label] (again)"
	brain.tap_intercom(intercom, label, stealth)
	var/quiet_text = stealth ? "Stealth: it is on AI Private with its speaker off, so crew do not hear it, but cyborgs and AIs on AI Private hear what it picks up." : "Its microphone and speaker are on, so people on its frequency hear the room."
	return success("You now listen through [label]. [quiet_text] Speech players make near it arrives as events with via=\"intercom\".")

/// Returns why the intercom cannot be listened through, or null.
/datum/ai_api_tool/awareness/control/listen_intercom/proc/get_intercom_problem(obj/item/radio/intercom/intercom, datum/ai_api_brain/ai/brain, stealth)
	if(length(brain.tapped_intercoms) >= AI_API_SURVEILLANCE_MAX_TAPS)
		return "You already listen through [AI_API_SURVEILLANCE_MAX_TAPS] intercoms, the most allowed. Turn one off first: [describe_candidates(assoc_to_keys(brain.tapped_intercoms))]."
	if(!intercom.on || (intercom.obj_flags & EMPED))
		return "That intercom is switched off, unpowered or jammed, so its microphone does nothing. Try an intercom in an area with power."
	if(stealth && intercom.freqlock)
		return "That intercom's frequency is locked, so it cannot be tuned to AI Private. Set stealth to false to listen on its own frequency, or pick another intercom."
	return null

/// Lists the intercoms the AI listens through.
/datum/ai_api_tool/awareness/control/list_listening
	name = "list_listening"
	description = "List the intercoms you currently listen through, with the area of each. Use listen_intercom to add or remove one."

/datum/ai_api_tool/awareness/control/list_listening/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error(missing_body_text)
	var/datum/ai_api_brain/ai/ai_brain = brain
	if(!length(ai_brain.tapped_intercoms))
		return success("You are not listening through any intercom. Use listen_intercom on one in view of your eye.")
	return success("You listen through: [english_list(assoc_to_keys(ai_brain.tapped_intercoms))].")
