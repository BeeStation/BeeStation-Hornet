/**
 * What the rounds digest looks at, and how two looks are compared.
 *
 * A snapshot is an assoc list of part name to that part's readings (see the AI_API_ROUNDS_PART_* defines). The diff
 * returns one line per change, so a digest says only what is new since the last one.
 */

/// Returns the injured or critical crew of the crew monitor's sensor rows, as an assoc list of name to state text such as "critical in Medbay".
/datum/ai_api_brain/ai/proc/collect_rounds_crew(list/sensors)
	var/list/injured = list()
	for(var/list/sensor as anything in sensors)
		if(!islist(sensor) || sensor["missing"] || isnull(sensor["life_status"]) || sensor["life_status"] == DEAD)
			continue
		var/state = get_rounds_crew_state(sensor)
		if(!state)
			continue
		var/name = escape_untrusted_text(sensor["name"], AI_API_ROUNDS_MAX_TEXT)
		var/area_name = sensor["area"] ? " in [escape_untrusted_text(sensor["area"], AI_API_ROUNDS_MAX_TEXT)]" : ""
		injured[name] = "[state][area_name]"
	return injured

/// Returns "critical" or "injured" for a sensor row, or null if the person is well or the sensors do not say.
/datum/ai_api_brain/ai/proc/get_rounds_crew_state(list/sensor)
	if(sensor["life_status"] != CONSCIOUS)
		return "critical"
	if(isnull(sensor["brutedam"]))
		return null
	var/total_damage = sensor["brutedam"] + sensor["burndam"] + sensor["toxdam"] + sensor["oxydam"]
	return total_damage >= AI_API_ROUNDS_INJURED_DAMAGE ? "injured" : null

/// Returns the readings of each station supermatter as an assoc list of area name to list(integrity percent, gas temperature).
/datum/ai_api_brain/ai/proc/collect_rounds_supermatter()
	var/list/readings = list()
	for(var/obj/machinery/power/supermatter_crystal/crystal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/supermatter_crystal))
		if(!crystal.include_in_cims || !isturf(crystal.loc) || !is_station_level(crystal.z))
			continue
		var/list/data = crystal.sm_ui_data()
		readings[escape_untrusted_text(get_area_name(crystal, TRUE), AI_API_ROUNDS_MAX_TEXT)] = list(round(data["integrity"]), round(data["gas_temperature"]))
	return readings

/// Returns the power and atmos alarms of the AI's alert panel as an assoc list of "Type alarm in Area" to TRUE.
/datum/ai_api_brain/ai/proc/collect_rounds_alarms()
	var/mob/living/silicon/ai/ai_pawn = pawn
	var/list/found = list()
	var/list/alarms = ai_pawn?.alert_control?.listener.alarms
	for(var/alarm_type in AI_API_ROUNDS_ALARM_TYPES)
		for(var/area_name in assoc_to_keys(alarms?[alarm_type]))
			found["[alarm_type] alarm in [escape_untrusted_text(area_name, AI_API_ROUNDS_MAX_TEXT)]"] = TRUE
	return found

/// Returns the connected Claude cyborgs that have been idle for a while, as an assoc list of name to TRUE.
/datum/ai_api_brain/ai/proc/collect_rounds_idle_cyborgs()
	var/mob/living/silicon/ai/ai_pawn = pawn
	var/list/idle = list()
	for(var/mob/living/silicon/robot/borg as anything in ai_pawn?.connected_robots)
		var/datum/ai_api_brain/cyborg/borg_brain = borg.get_ai_api_brain()
		if(!istype(borg_brain) || !borg_brain.idle_since || world.time - borg_brain.idle_since < AI_API_ROUNDS_IDLE_TIME)
			continue
		idle[escape_untrusted_text(borg.real_name, AI_API_ROUNDS_MAX_TEXT)] = TRUE
	return idle

/// Returns a snapshot of everything the digest watches.
/datum/ai_api_brain/ai/proc/collect_rounds_snapshot()
	var/list/sensors
	if(GLOB.crewmonitor && pawn)
		sensors = GLOB.crewmonitor.ui_data(pawn)["sensors"]
	return list(
		AI_API_ROUNDS_PART_CREW = collect_rounds_crew(sensors),
		AI_API_ROUNDS_PART_SM = collect_rounds_supermatter(),
		AI_API_ROUNDS_PART_ALARMS = collect_rounds_alarms(),
		AI_API_ROUNDS_PART_IDLE = collect_rounds_idle_cyborgs(),
	)

/// Returns the lines that say what changed from the old snapshot to the new one. Empty when nothing did.
/proc/ai_api_rounds_diff(list/old, list/current)
	RETURN_TYPE(/list)
	var/list/lines = list()
	lines += ai_api_rounds_diff_crew(old?[AI_API_ROUNDS_PART_CREW], current?[AI_API_ROUNDS_PART_CREW])
	lines += ai_api_rounds_diff_supermatter(old?[AI_API_ROUNDS_PART_SM], current?[AI_API_ROUNDS_PART_SM])
	lines += ai_api_rounds_diff_new_keys("New alarms", old?[AI_API_ROUNDS_PART_ALARMS], current?[AI_API_ROUNDS_PART_ALARMS])
	lines += ai_api_rounds_diff_new_keys("Cyborgs now idle", old?[AI_API_ROUNDS_PART_IDLE], current?[AI_API_ROUNDS_PART_IDLE])
	return lines

/// Returns lines for crew that are newly hurt or whose state changed, and one for those who recovered.
/proc/ai_api_rounds_diff_crew(list/old, list/current)
	var/list/lines = list()
	var/list/changed = list()
	for(var/name in current)
		if(old?[name] != current[name])
			changed += "[name] [current[name]]"
	if(length(changed))
		lines += "Crew: [ai_api_rounds_join_capped(changed)]."
	var/list/recovered = list()
	for(var/name in old)
		if(!current?[name])
			recovered += name
	if(length(recovered))
		lines += "No longer hurt or gone from sensors: [ai_api_rounds_join_capped(recovered)]."
	return lines

/// Returns a line for each supermatter whose integrity or temperature moved enough, or that started below full integrity.
/proc/ai_api_rounds_diff_supermatter(list/old, list/current)
	var/list/lines = list()
	for(var/area_name in current)
		var/list/now = current[area_name]
		var/list/before = old?[area_name]
		if(!before)
			if(now[1] < 100)
				lines += "Supermatter in [area_name]: integrity [now[1]]%, [now[2]] K."
			continue
		var/temperature_step = max(abs(before[2]) * AI_API_ROUNDS_SM_TEMPERATURE_PERCENT / 100, 1)
		if(abs(now[1] - before[1]) < AI_API_ROUNDS_SM_INTEGRITY_STEP && abs(now[2] - before[2]) < temperature_step)
			continue
		lines += "Supermatter in [area_name]: integrity [now[1]]% ([ai_api_rounds_trend_word(before[1], now[1])], was [before[1]]%), [now[2]] K ([ai_api_rounds_trend_word(before[2], now[2])], was [before[2]] K)."
	return lines

/// Returns "rising", "falling" or "steady".
/proc/ai_api_rounds_trend_word(old, current)
	if(current == old)
		return "steady"
	return current > old ? "rising" : "falling"

/// Returns a line naming the keys of current that old does not have, or nothing.
/proc/ai_api_rounds_diff_new_keys(label, list/old, list/current)
	var/list/added = list()
	for(var/key in current)
		if(!old?[key])
			added += key
	if(!length(added))
		return list()
	return list("[label]: [ai_api_rounds_join_capped(added)].")

/// Returns the entries joined with commas, ending with "and N more" when there are too many.
/proc/ai_api_rounds_join_capped(list/entries)
	var/list/shown = entries.Copy(1, min(length(entries), AI_API_ROUNDS_MAX_LISTED) + 1)
	var/hidden = length(entries) - length(shown)
	return "[shown.Join(", ")][hidden > 0 ? " and [hidden] more" : ""]"
