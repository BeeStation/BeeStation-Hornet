// What each mind reads about the other: the prompt text, and the planner's digest of what the front desk did.

/// Returns the short prompt of this mind, or "" for an AI that plays alone.
/datum/ai_api_brain/ai/proc/get_tier_prompt()
	switch(tier_role)
		if(AI_API_TIER_FRONT_DESK)
			return AI_API_TIERS_FRONT_DESK_PROMPT
		if(AI_API_TIER_PLANNER)
			return AI_API_TIERS_PLANNER_PROMPT
	return ""

/// world.time at which the planner last read the front desk digest. Held by the planner.
/datum/ai_api_brain/ai/var/last_digest_time = 0

/**
 * Returns what the front desk did and heard since the planner last ran, from the activity log: at most
 * AI_API_TIERS_DIGEST_MAX_LINES short lines, newest last. "" for the front desk and for a quiet spell.
 */
/datum/ai_api_brain/ai/proc/get_front_desk_digest_section()
	var/datum/ai_api_brain/ai/primary = get_primary()
	if(tier_role != AI_API_TIER_PLANNER || primary == src)
		return ""
	var/since = last_digest_time
	last_digest_time = world.time
	var/list/entries = SSai_api.activity_log?.entries
	var/list/lines = list()
	for(var/index in length(entries) to 1 step -1)
		var/datum/ai_api_activity_entry/entry = entries[index]
		if(entry.world_time <= since || length(lines) >= AI_API_TIERS_DIGEST_MAX_LINES)
			break
		if(entry.source != primary.source_name || !is_digest_entry(entry))
			continue
		lines.Insert(1, "[entry.station_time] [copytext(replacetext("[entry.kind]: [entry.text]", "\n", " "), 1, AI_API_TIERS_DIGEST_LINE_LENGTH + 1)]")
	var/engine_line = describe_engine_status()
	if(!length(lines) && !engine_line)
		return ""
	if(engine_line)
		lines += engine_line
	return "Front desk since you last ran:\n[lines.Join("\n")]"

/// Returns one line with the state of the station's supermatter, so the planner need not ask for it, or "" when there is none or the engine has never run.
/datum/ai_api_brain/ai/proc/describe_engine_status()
	var/list/readings = list()
	for(var/obj/machinery/power/supermatter_crystal/crystal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/supermatter_crystal))
		if(!crystal.include_in_cims || !is_station_level(crystal.z) || length(readings) >= AI_API_TIERS_DIGEST_MAX_ENGINES)
			continue
		if(crystal.get_status() == SUPERMATTER_INACTIVE)
			continue
		var/list/data = crystal.sm_ui_data()
		readings += "integrity [round(crystal.get_integrity_percent())]%, [round(data["gas_temperature"])] K of [round(data["temp_limit"])] K limit"
	return length(readings) ? "Engine: [readings.Join("; ")]" : ""

/// Returns TRUE if the activity entry is something the front desk did or heard that the planner should know: a tool call, a spoken line, or radio and speech it heard.
/datum/ai_api_brain/ai/proc/is_digest_entry(datum/ai_api_activity_entry/entry)
	if(entry.kind == AI_API_ACTIVITY_TOOL_CALL || entry.kind == AI_API_ACTIVITY_SAY)
		return TRUE
	return entry.kind == AI_API_ACTIVITY_EVENT && (findtext(entry.text, "[AI_API_EVENT_RADIO]:") == 1 || findtext(entry.text, "[AI_API_EVENT_SPEECH]:") == 1 || findtext(entry.text, "[AI_API_EVENT_BORG_REPORT]:") == 1)
