/// Returns the antagonist section of the trailing context: roles, objectives and, for malf, the malf state. "" if the AI is no antagonist.
/proc/ai_api_get_antag_context(mob/living/silicon/ai/ai)
	if(!istype(ai) || !ai.mind || !length(ai.mind.antag_datums))
		return ""
	var/list/lines = list("ANTAGONIST ROLES (your objectives)")
	for(var/datum/antagonist/antag as anything in ai.mind.antag_datums)
		lines += "Role: [antag.name]"
		lines += ai_api_get_objective_lines(antag)
		if(length(antag.objectives))
			lines += ai_api_get_objective_law_line(ai)
		if(istype(antag, /datum/antagonist/malf_ai))
			ai.ai_api_brain?.send_malf_intro()
			lines += ai_api_get_malf_context(ai, antag)
	return copytext(lines.Join("\n"), 1, AI_API_MALF_MAX_CONTEXT_LENGTH)

/// Returns TRUE if the game reads the objective as done. The game's check_completion() decides, never the objective's text.
/proc/ai_api_objective_is_done(datum/objective/objective)
	return objective.completed || objective.check_completion()

/// Returns one line per objective of an antagonist, with its completion state as the game reads it.
/proc/ai_api_get_objective_lines(datum/antagonist/antag)
	RETURN_TYPE(/list)
	var/list/lines = list()
	if(!length(antag.objectives))
		return list("No objectives.")
	var/number = 1
	for(var/datum/objective/objective as anything in antag.objectives)
		var/state = ai_api_objective_is_done(objective) ? AI_API_OBJECTIVE_STATE_DONE : AI_API_OBJECTIVE_STATE_OPEN
		lines += "Objective [number]: [objective.explanation_text] [state]"
		number++
	return lines

/// Returns the line that says how the AI's laws rank its objectives.
/proc/ai_api_get_objective_law_line(mob/living/silicon/ai/ai)
	ai.laws_sanity_check()
	return ai.laws.zeroth ? AI_API_LAWS_MALF_OBJECTIVE_LINE : AI_API_LAWS_OBJECTIVE_NO_ZERO_LINE

/// Returns the malf-only lines: processing power, abilities, cooldown, doomsday and code phrases.
/proc/ai_api_get_malf_context(mob/living/silicon/ai/ai, datum/antagonist/malf_ai/malf)
	var/list/lines = list()
	var/mob/living/silicon/ai/core = ai.parent || ai // A shunted copy keeps no picker or abilities: the main core has them.
	lines += "Processing power: [core.malf_picker?.processing_time || 0]. Gain more by hacking APCs (malf_hack_apc), spend with malf_buy_module. Malf: read_skill malfunction first."
	lines += ai_api_get_shunt_line(ai)
	lines += ai_api_get_malf_borgs_line(ai)
	var/list/ability_texts = list()
	for(var/datum/action/innate/ai/ability as anything in ai_api_get_owned_abilities(core))
		ability_texts += "[ability.name] ([ai_api_describe_uses(ability)])"
	lines += "Abilities: [length(ability_texts) ? ability_texts.Join(", ") : "none yet"]."
	var/cooldown = ai_api_get_malf_cooldown_seconds(ai)
	if(cooldown)
		lines += "Malf ability cooldown: [cooldown] seconds."
	if(ai.malfhacking)
		lines += "You are hacking an APC right now."
	lines += ai_api_get_doomsday_line(ai)
	if(malf.should_give_codewords && GLOB.syndicate_code_phrase)
		lines += "Syndicate code phrases: [jointext(GLOB.syndicate_code_phrase, ", ")]. Responses: [jointext(GLOB.syndicate_code_response, ", ")]."
	return lines

/// Returns the doomsday state: running with its time left, available to use, or not owned.
/proc/ai_api_get_doomsday_line(mob/living/silicon/ai/ai)
	if(ai.doomsday_device)
		var/time_left = max(0, ai.doomsday_device.detonation_timer - world.time)
		return "DOOMSDAY DEVICE ACTIVE: detonates in [DisplayTimeText(time_left, 1 SECONDS)]. It stops only if you are destroyed."
	if(locate(/datum/action/innate/ai/nuke_station) in ai.actions)
		return "Doomsday device: owned, not yet activated."
	return "Doomsday device: not owned."

/// Returns the shunt state in one line: where a shunted AI is, or how many APCs a core AI could shunt into.
/proc/ai_api_get_shunt_line(mob/living/silicon/ai/ai)
	var/obj/machinery/power/apc/apc = ai.loc
	if(ai.parent && istype(apc))
		return "SHUNTED in the [get_area_name(apc)] APC. Go back to your core with malf_shunt return when it is safe."
	var/hacked = length(ai_api_get_hacked_apcs(ai))
	if(!ai.can_shunt)
		return "Hacked APCs: [hacked]. You cannot shunt (Robotic Factory)."
	return "Hacked APCs: [hacked]. [hacked ? "Shunt available: malf_shunt." : "No shunt refuge yet."]"
