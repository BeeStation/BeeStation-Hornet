/datum/ai_api_tool/awareness/records/security_record/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_tool_result/unavailable = get_unavailable(brain)
	if(unavailable)
		return unavailable
	var/action = get_choice_arg(input, "action", AI_API_SECREC_ACTIONS)
	if(!action)
		return error("\"action\" must be one of: [english_list(AI_API_SECREC_ACTIONS)]. You gave [echo_text(input?["action"])].")
	var/status
	if(action == AI_API_SECREC_SET_STATUS)
		status = get_status_arg(input)
		if(!status)
			return error("\"status\" must be one of: [english_list(WANTED_STATUSES())]. You gave [echo_text(input?["status"])].")
	var/obj/machinery/computer/records/security/console = find_console()
	if(!console)
		return error("No working security records console is reachable: none is powered and intact on the station. Try again when one is repaired.")
	var/datum/ai_api_tool_result/picked = pick_record(brain, input)
	if(istype(picked, /datum/ai_api_tool_result))
		return picked
	var/datum/record/crew/record = picked
	switch(action)
		if(AI_API_SECREC_VIEW)
			return success("[clean(brain, record.name, AI_API_RECORD_MAX_SHORT_LENGTH)]: [describe_security(brain, record)]")
		if(AI_API_SECREC_SET_STATUS)
			return set_status(brain, input, console, record, status)
	return add_crime(brain, input, console, record)

/// Sets the record's wanted status as the console's set_wanted does, and writes the reason in the security note.
/datum/ai_api_tool/awareness/records/security_record/proc/set_status(datum/ai_api_brain/brain, list/input, obj/machinery/computer/records/security/console, datum/record/crew/record, status)
	var/reason = get_record_text(input, "reason", AI_API_SECREC_MAX_TEXT_LENGTH, "Give the reason, written on the record where security reads it.")
	if(istype(reason, /datum/ai_api_tool_result))
		return reason
	if(status == WANTED_ARREST && !length(record.crimes))
		return error("Arrest needs a crime on the record. Use action add_crime (it files the warrant and sets Arrest), or pick another status.")
	var/mob/living/silicon/ai/ai = brain.pawn
	if(!record.set_wanted_status(console, status))
		return error("The record refused the status \"[status]\".")
	record.set_security_note(add_reason_to_note(record.security_note, reason))
	ai.investigate_log("[key_name(ai)] set [record.name]'s status to [status] through the security records, reason: [reason]", INVESTIGATE_RECORDS)
	SSai_api.log_activity(brain.source_name, AI_API_ACTIVITY_CONTROL, "set [record.name]'s security status to [status]: [reason]")
	return success("[clean(brain, record.name, AI_API_RECORD_MAX_SHORT_LENGTH)] is now [status]. The reason is on their record.")

/// Files a crime on the record through its own add_crime, which sets Arrest, updates the HUDs and sends the person their warrant.
/datum/ai_api_tool/awareness/records/security_record/proc/add_crime(datum/ai_api_brain/brain, list/input, obj/machinery/computer/records/security/console, datum/record/crew/record)
	var/crime = get_record_text(input, "crime", AI_API_SECREC_MAX_CRIME_NAME_LENGTH, "Give the crime's name, at most [AI_API_SECREC_MAX_CRIME_NAME_LENGTH] characters.")
	if(istype(crime, /datum/ai_api_tool_result))
		return crime
	var/details = get_record_text(input, "details", AI_API_SECREC_MAX_TEXT_LENGTH, "Give what happened, in a believable sentence.")
	if(istype(details, /datum/ai_api_tool_result))
		return details
	var/mob/living/silicon/ai/ai = brain.pawn
	if(!record.add_crime(ai, crime, AI_API_SECREC_WARRANT_FINE, details, console))
		return error("The record refused the crime. Check the crime name and details.")
	SSai_api.log_activity(brain.source_name, AI_API_ACTIVITY_CONTROL, "filed the crime \"[crime]\" on [record.name]: [details]")
	return success("Filed \"[crime]\" on [clean(brain, record.name, AI_API_RECORD_MAX_SHORT_LENGTH)]. They are now [record.wanted_status].")

/// Returns the game's own spelling of the status the input names (ignoring case), or null if it names none of them.
/datum/ai_api_tool/awareness/records/security_record/proc/get_status_arg(list/input)
	var/given = get_text_arg(input, "status", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!given)
		return null
	for(var/status in WANTED_STATUSES())
		if(LOWER_TEXT(status) == LOWER_TEXT(given))
			return status
	return null

/// Returns the note with the reason after what it already says. An unwritten note is replaced.
/datum/ai_api_tool/awareness/records/security_record/proc/add_reason_to_note(note, reason)
	if(!length(note) || note == AI_API_SECREC_EMPTY_NOTE)
		return reason
	return "[note][AI_API_SECREC_NOTE_SEPARATOR][reason]"
