/**
 * Finds the security records console the AI works through, and reads and checks the tool's text arguments.
 *
 * Silicons are refused by the console's own ui_act, so the tool calls the record procs the console calls
 * (set_wanted_status, add_crime) with the console as the origin. Logs, HUD updates and citation messages come from those procs.
 */
/datum/ai_api_tool/awareness/records/security_record
	name = "security_record"
	description = "View a crew member's security record, set their wanted status, or file a crime (a warrant) on them. Needs a working security console."
	/// Whether a console on any level counts. Only tests set this, since their floor is not a station level.
	var/count_any_level = FALSE

/datum/ai_api_tool/awareness/records/security_record/build_input_schema()
	return make_schema(list(
		"action" = choice_property("view reads the record. set_status needs status and reason. add_crime needs crime and details.", AI_API_SECREC_ACTIONS),
		"name" = text_property("Crew name; unique prefix works.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"status" = text_property("For set_status: None, Suspected, Arrest, Incarcerated, Parole or Discharged.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"reason" = text_property("For set_status: why, written on the record where security reads it.", AI_API_SECREC_MAX_TEXT_LENGTH),
		"crime" = text_property("For add_crime: the crime's name.", AI_API_SECREC_MAX_CRIME_NAME_LENGTH),
		"details" = text_property("For add_crime: what happened.", AI_API_SECREC_MAX_TEXT_LENGTH),
	), list("action", "name"))

/// Returns TRUE if the console is on the station, or on any level when the tool is set to count them (tests).
/datum/ai_api_tool/awareness/records/security_record/proc/is_console_level(obj/machinery/computer/records/security/console)
	return count_any_level || is_station_level(console.z)

/// Returns a working security records console on the station, or null if there is none. Syndicate consoles do not count.
/datum/ai_api_tool/awareness/records/security_record/proc/find_console()
	for(var/obj/machinery/computer/records/security/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/records/security))
		if(!is_console_level(console) || !console.is_operational)
			continue
		if(ACCESS_SYNDICATE in console.req_one_access)
			continue
		return console
	return null

/// Returns the text argument made safe for a record (HTML encoded, as the console does), or an error result if it is missing, too long or filtered.
/datum/ai_api_tool/awareness/records/security_record/proc/get_record_text(list/input, key, max_length, hint)
	var/text = get_text_arg(input, key, max_length)
	if(!text)
		return error("[describe_text_arg_problem(input, key, max_length)] [hint]")
	if(CHAT_FILTER_CHECK(text))
		return error("\"[key]\" contains a word the chat filter blocks. Reword it.")
	return sanitize(text)

/// Returns the record the name picks, or an error result saying why no single record matches.
/datum/ai_api_tool/awareness/records/security_record/proc/pick_record(datum/ai_api_brain/brain, list/input)
	var/query = get_text_arg(input, "name", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "name", AI_API_AWARE_MAX_QUERY_LENGTH)] Give the crew name; crew_record with no name lists them.")
	var/list/names = list()
	for(var/datum/record/crew/record as anything in GLOB.manifest.general)
		names |= "[record.name]"
	var/list/matches = ai_api_match_names(names, query)
	var/shown_query = clean(brain, query, AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!length(matches))
		return error("No crew record is named \"[shown_query]\". Close names: [describe_candidates(get_close_names(brain, query))].")
	if(length(matches) > 1)
		return error("[length(matches)] records match \"[shown_query]\": [describe_candidates(matches)]. Call again with the full name.")
	var/list/same_name = list()
	for(var/datum/record/crew/record as anything in GLOB.manifest.general)
		if("[record.name]" == matches[1])
			same_name += record
	if(length(same_name) > 1)
		return error("[length(same_name)] records share the name \"[shown_query]\", so the tool will not guess. Use crew_record to read them.")
	return same_name[1]
