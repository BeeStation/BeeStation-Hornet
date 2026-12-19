/// Reports the security level, alarms, shuttle and time.
/datum/ai_api_tool/awareness/station_status
	name = "station_status"
	description = "Station overview: security level, alarms by area, shuttle, station time."

/datum/ai_api_tool/awareness/station_status/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_problem(ai, need_eye = FALSE)
	if(problem)
		return error(problem)
	var/list/lines = list(
		"Security level: [SSsecurity_level.get_current_level_as_text()]. Station time [station_time_timestamp("hh:mm")].",
		get_shuttle_text(),
	)
	lines += get_alarm_lines(ai)
	return success(lines.Join("\n"))

/// Returns the emergency shuttle state with its timer.
/datum/ai_api_tool/awareness/station_status/proc/get_shuttle_text()
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	if(!shuttle)
		return "Emergency shuttle: none."
	switch(shuttle.mode)
		if(SHUTTLE_IDLE)
			return "Emergency shuttle: not called."
		if(SHUTTLE_CALL)
			return "Emergency shuttle: called, arrives in [shuttle.getTimerStr()]."
		if(SHUTTLE_DOCKED)
			return "Emergency shuttle: docked, departs in [shuttle.getTimerStr()]."
		if(SHUTTLE_ESCAPE)
			return "Emergency shuttle: departed, arrives at its destination in [shuttle.getTimerStr()]."
		if(SHUTTLE_RECALL)
			return "Emergency shuttle: call recalled."
	return "Emergency shuttle: [shuttle.mode]."

/// Returns one line per alarm type from the alarm listener the AI's alert panel uses.
/datum/ai_api_tool/awareness/station_status/proc/get_alarm_lines(mob/living/silicon/ai/ai)
	var/list/lines = list()
	var/list/alarms = ai.alert_control?.listener.alarms
	for(var/alarm_type in alarms)
		var/list/area_names = assoc_to_keys(alarms[alarm_type])
		if(!length(area_names))
			continue
		var/list/shown = list()
		for(var/i in 1 to min(length(area_names), AI_API_AWARE_MAX_ALARM_AREAS))
			shown += area_names[i]
		var/more = length(area_names) - length(shown)
		lines += "[alarm_type] alarm: [shown.Join(", ")][more > 0 ? " and [more] more" : ""]"
	if(!length(lines))
		lines += "No alarms."
	return lines

/// Reports the power, air and cameras of one area.
/datum/ai_api_tool/awareness/area_info
	name = "area_info"
	description = "Power, air alarm and cameras of a station area."

/datum/ai_api_tool/awareness/area_info/build_input_schema()
	return make_schema(list("area_name" = text_property("Area name; unique prefix works.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("area_name"))

/datum/ai_api_tool/awareness/area_info/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_problem(ai, need_eye = FALSE)
	if(problem)
		return error(problem)
	var/query = get_text_arg(input, "area_name", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("No area name was given. Set area_name to an area such as [describe_candidates(assoc_to_keys(get_known_areas()))].")
	var/list/areas = get_known_areas()
	var/list/matches = ai_api_best_area_name_matches(assoc_to_keys(areas), query)
	if(!length(matches))
		return error("No station area is called \"[query]\". Use the exact name of an area with an APC or camera, for example [describe_candidates(get_suggested_names(areas, query))]; camera_list also shows area names.")
	if(length(matches) > 1)
		return error("\"[query]\" matches several areas: [describe_candidates(matches)]. Use a longer or exact area name.")
	var/area/found = areas[matches[1]]
	return success("[matches[1]]\n[get_power_text(found)]\n[get_air_text(found)]\n[get_camera_text(found)]")

/// Returns an assoc list of area name to area for the areas with an APC or a camera.
/datum/ai_api_tool/awareness/area_info/proc/get_known_areas()
	var/list/known = list()
	for(var/area/candidate as anything in get_sorted_areas())
		if(candidate.apc || length(candidate.cameras))
			known[ai_api_display_name(candidate.name)] = candidate
	return known

/// Returns up to a few of the area names that share a word with the query, else the first names, for an error that shows what to ask for.
/datum/ai_api_tool/awareness/area_info/proc/get_suggested_names(list/areas, query)
	var/list/query_words = ai_api_cyborg_split_words(query)
	var/list/sharing = list()
	for(var/area_name in areas)
		for(var/word in query_words)
			if(length(word) >= AI_API_AWARE_MIN_SUGGEST_WORD && findtext(LOWER_TEXT(area_name), word))
				sharing += area_name
				break
	return length(sharing) ? sharing : assoc_to_keys(areas)

/// Returns what the APC of the area reports.
/datum/ai_api_tool/awareness/area_info/proc/get_power_text(area/found)
	var/obj/machinery/power/apc/apc = found.apc
	if(!apc)
		return "No APC."
	var/charge = apc.cell ? "[round(apc.cell.percent())]%" : "no cell"
	return "APC: equipment [get_channel_text(apc.equipment)], lighting [get_channel_text(apc.lighting)], environment [get_channel_text(apc.environ)], charge [charge][apc.operating ? "" : ", master breaker off"]."

/// Returns on or off for an APC channel setting (0 and 1 are off, 2 and 3 are on).
/datum/ai_api_tool/awareness/area_info/proc/get_channel_text(setting)
	return (setting >= APC_CHANNEL_ON) ? "on" : "off"

/// Returns the worst air alarm state in the area.
/datum/ai_api_tool/awareness/area_info/proc/get_air_text(area/found)
	var/worst
	for(var/obj/machinery/airalarm/alarm in found)
		if(isnull(worst) || alarm.danger_level > worst)
			worst = alarm.danger_level
	switch(worst)
		if(null)
			return "No air alarm."
		if(AIR_ALARM_ALERT_HAZARD)
			return "Air alarm: HAZARD."
		if(AIR_ALARM_ALERT_WARNING)
			return "Air alarm: warning."
	return "Air alarm: normal."

/// Returns the cameras of the area and whether they work.
/datum/ai_api_tool/awareness/area_info/proc/get_camera_text(area/found)
	var/list/tags = list()
	for(var/obj/machinery/camera/camera as anything in found.cameras)
		if(length(tags) >= AI_API_AWARE_MAX_CANDIDATES)
			break
		tags += "[camera.c_tag][camera.can_use() ? "" : " (down)"]"
	return length(tags) ? "Cameras: [tags.Join("; ")]." : "No cameras."
