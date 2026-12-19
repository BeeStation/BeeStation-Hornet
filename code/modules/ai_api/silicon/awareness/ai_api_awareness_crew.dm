/// Lists the crew manifest.
/datum/ai_api_tool/awareness/crew_manifest
	name = "crew_manifest"
	description = "The crew manifest: name and rank, by department."

/datum/ai_api_tool/awareness/crew_manifest/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_problem(ai, need_eye = FALSE)
	if(problem)
		return error(problem)
	if(!GLOB.manifest)
		return error("The crew manifest is not available yet. Try again after the round has started.")
	var/list/manifest = GLOB.manifest.get_manifest()
	var/list/lines = list()
	var/listed = 0
	for(var/department in manifest)
		var/list/people = list()
		for(var/list/entry as anything in manifest[department])
			if(listed++ >= AI_API_AWARE_MAX_CREW)
				continue
			people += "[entry["name"]] ([entry["rank"]])"
		if(length(people))
			lines += "[department]: [people.Join(", ")]"
	if(!length(lines))
		return success("The manifest is empty.")
	if(listed > AI_API_AWARE_MAX_CREW)
		lines += "...and [listed - AI_API_AWARE_MAX_CREW] more."
	return success(lines.Join("\n"))

/// Shows what the crew monitor shows.
/datum/ai_api_tool/awareness/crew_monitor
	name = "crew_monitor"
	description = "Crew monitor: job, and by sensor level health and location, for crew with sensors on. Optional filter."

/datum/ai_api_tool/awareness/crew_monitor/build_input_schema()
	return make_schema(list("filter" = text_property("Text a name, job or area must contain.", AI_API_AWARE_MAX_QUERY_LENGTH)))

/datum/ai_api_tool/awareness/crew_monitor/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_problem(ai, need_eye = FALSE)
	if(problem)
		return error(problem)
	var/filter = LOWER_TEXT(get_text_arg(input, "filter", AI_API_AWARE_MAX_QUERY_LENGTH))
	if(!GLOB.crewmonitor)
		return error("The crew monitor is not available right now. Try crew_manifest instead.")
	var/list/data = GLOB.crewmonitor.ui_data(ai)
	var/list/lines = list()
	var/matched = 0
	for(var/list/sensor as anything in data["sensors"])
		var/line = describe_sensor(sensor)
		if(filter && !findtext(LOWER_TEXT(line), filter))
			continue
		if(matched++ < result_cap(AI_API_AWARE_MAX_CREW))
			lines += line
	if(!matched)
		return success("No crew sensors match.")
	if(matched > length(lines))
		var/hidden = matched - length(lines)
		lines += "...and [hidden] more. Use filter."
		add_large_search_hint(lines, "crew", hidden)
	return success(lines.Join("\n"))

/// Returns the one-line text for a crew monitor entry. Fields the sensor level hides are left out.
/datum/ai_api_tool/awareness/crew_monitor/proc/describe_sensor(list/sensor)
	var/list/parts = list("[sensor["name"]]", "[sensor["assignment"] || "unknown job"]")
	if(!isnull(sensor["life_status"]))
		parts += (sensor["life_status"] == DEAD) ? "DEAD" : (sensor["life_status"] == CONSCIOUS ? "alive" : "critical or unconscious")
	if(!isnull(sensor["brutedam"]))
		parts += "damage [sensor["brutedam"]]/[sensor["burndam"]]/[sensor["toxdam"]]/[sensor["oxydam"]]"
	if(sensor["area"])
		parts += "in [sensor["area"]]"
	parts += sensor["can_track"] ? "trackable" : "not trackable"
	return parts.Join(", ")
