/// Returns the antagonist section of the trailing context: roles, objectives and, for malf, the malf state. "" if the AI is no antagonist.
/proc/ai_api_get_antag_context(mob/living/silicon/ai/ai)
	if(!istype(ai) || !ai.mind || !length(ai.mind.antag_datums))
		return ""
	var/list/lines = list("ANTAGONIST ROLES (your objectives; pursue them, within what your laws allow)")
	for(var/datum/antagonist/antag as anything in ai.mind.antag_datums)
		lines += "Role: [antag.name]"
		lines += ai_api_get_objective_lines(antag)
		if(istype(antag, /datum/antagonist/malf_ai))
			lines += ai_api_get_malf_context(ai, antag)
	return copytext(lines.Join("\n"), 1, AI_API_MALF_MAX_CONTEXT_LENGTH)

/// Returns one line per objective of an antagonist, with its completion state.
/proc/ai_api_get_objective_lines(datum/antagonist/antag)
	var/list/lines = list()
	if(!length(antag.objectives))
		return list("No objectives.")
	var/number = 1
	for(var/datum/objective/objective as anything in antag.objectives)
		var/state = (objective.completed || objective.check_completion()) ? "complete" : "not complete"
		lines += "Objective [number]: [objective.explanation_text] ([state])"
		number++
	return lines

/// Returns the malf-only lines: processing power, abilities, cooldown, doomsday and code phrases.
/proc/ai_api_get_malf_context(mob/living/silicon/ai/ai, datum/antagonist/malf_ai/malf)
	var/list/lines = list()
	lines += "Processing power: [ai.malf_picker?.processing_time || 0]. Gain more by hacking APCs (malf_hack_apc). Spend it with malf_buy_module."
	lines += "Your objectives come from your zeroth law; the other laws still bind you unless that law says otherwise."
	var/list/ability_texts = list()
	for(var/datum/action/innate/ai/ability as anything in ai_api_get_owned_abilities(ai))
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
