// The module decision. A cyborg with no model asks its AI which module to take. The front desk must not answer that itself: the
// planner is woken at once with what it needs to choose well (modules in use, threat signs, the alert level), and the front desk
// does not hear the cyborg's line while the planner has it. The cyborg is found by its state (no model), never by the words it said.

/// When each cyborg last asked, as an assoc list of the cyborg's weakref to world.time. Held by the front desk.
/datum/ai_api_brain/ai/var/list/module_ask_times = list()

/// A modelless cyborg of this AI that speaks on Binary has its question sent to the planner, and only to it: the front desk does not hear that line.
/datum/ai_api_brain/ai/hear_binary(mob/living/speaker, raw_message)
	if(ask_planner_about_module(speaker))
		return
	return ..()

/// Wakes the planner with the module decision when the speaker is a cyborg of this AI that has no model, at most once per cooldown per cyborg.
/// Returns TRUE if the planner has the cyborg's line (new or pending within the cooldown), so the front desk must not hear it as well.
/datum/ai_api_brain/ai/proc/ask_planner_about_module(mob/living/speaker)
	if(tier_role != AI_API_TIER_FRONT_DESK || !planner || !pawn || !iscyborg(speaker))
		return FALSE
	var/mob/living/silicon/robot/borg = speaker
	if(borg.connected_ai != pawn || !ai_api_tiers_is_modelless(borg))
		return FALSE
	var/datum/weakref/borg_ref = WEAKREF(borg)
	var/last_ask = module_ask_times[borg_ref]
	if(!last_ask || world.time - last_ask >= AI_API_TIERS_MODULE_ASK_COOLDOWN)
		module_ask_times[borg_ref] = world.time
		queue_event(AI_API_EVENT_MODULE_DECISION, get_module_decision_text(borg))
	// A paused planner leaves the decision with the front desk, which then hears the line.
	return planner.is_available()

/// Returns the event text that asks the planner to choose a module for the cyborg: a one-line summary, then the data it decides with.
/datum/ai_api_brain/ai/proc/get_module_decision_text(mob/living/silicon/robot/borg)
	var/borg_name = escape_untrusted_text(borg.real_name, AI_API_SILICON_MAX_NAME_LENGTH)
	var/list/lines = list("[borg_name] has no module and asks which to take: decide, and tell it with planner_to_cyborgs.")
	lines += "Modules in use: [ai_api_tiers_describe_module_counts(borg)]."
	lines += "Alert level: [SSsecurity_level.get_current_level_as_text()]."
	var/list/signs = get_threat_signs()
	var/mob/living/silicon/ai/ai_pawn = pawn
	if(is_malf_role() || ai_pawn?.laws?.zeroth)
		signs += "your laws or objectives may call for force"
	lines += length(signs) ? "Threat signs: [signs.Join("; ")]." : "Threat signs: none heard recently."
	lines += AI_API_TIERS_MODULE_RULE
	return lines.Join("\n")

/// Returns up to AI_API_TIERS_THREAT_MAX_SIGNS short texts of recent events this AI heard that name a threat or an injury, newest first.
/datum/ai_api_brain/ai/proc/get_threat_signs()
	var/datum/ai_api_brain/ai/primary = get_primary()
	var/list/entries = SSai_api.activity_log?.entries
	var/list/texts = list()
	var/scanned = 0
	for(var/index in length(entries) to 1 step -1)
		var/datum/ai_api_activity_entry/entry = entries[index]
		if(++scanned > AI_API_TIERS_THREAT_SCAN_ENTRIES || world.time - entry.world_time > AI_API_TIERS_THREAT_WINDOW)
			break
		if(entry.source == primary.source_name && entry.kind == AI_API_ACTIVITY_EVENT && ai_api_tiers_is_threat_event(entry.text))
			texts += copytext(replacetext(entry.text, "\n", " "), 1, AI_API_TIERS_THREAT_SIGN_LENGTH + 1)
		if(length(texts) >= AI_API_TIERS_THREAT_MAX_SIGNS)
			break
	return texts

/// Returns TRUE if the cyborg has no model yet, or only the Default one.
/proc/ai_api_tiers_is_modelless(mob/living/silicon/robot/borg)
	return !borg.model || borg.model.type == /obj/item/robot_model

/// Returns TRUE if the activity text is a heard event of a kind that can show a threat, with a threat word in it.
/proc/ai_api_tiers_is_threat_event(text)
	var/kind_found = FALSE
	for(var/kind in AI_API_TIERS_THREAT_EVENT_KINDS)
		if(findtext(text, "[kind]:") == 1)
			kind_found = TRUE
			break
	if(!kind_found)
		return FALSE
	var/lowered = LOWER_TEXT(text)
	for(var/keyword in AI_API_TIERS_THREAT_KEYWORDS)
		if(findtext(lowered, keyword))
			return TRUE
	return FALSE

/// Returns the modules the cyborg can choose with how many cyborgs have each, like "Engineering x2, Medical x0, Security x0".
/proc/ai_api_tiers_describe_module_counts(mob/living/silicon/robot/asker)
	var/list/in_use = list()
	for(var/mob/living/silicon/robot/other as anything in GLOB.cyborg_list)
		if(other != asker && !ai_api_tiers_is_modelless(other))
			in_use += other.model.name
	return ai_api_tiers_format_module_counts(assoc_to_keys(asker.get_selectable_models()), in_use)

/// Returns "Name xN" for each available module name, with N the times it appears in in_use, in the order of available.
/proc/ai_api_tiers_format_module_counts(list/available, list/in_use)
	var/list/parts = list()
	for(var/module_name in available)
		var/count = 0
		for(var/used_name in in_use)
			if(used_name == module_name)
				count++
		parts += "[module_name] x[count]"
	return length(parts) ? parts.Join(", ") : "none to choose from"
