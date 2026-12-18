/**
 * Shared checks and name matching for the crew record tools.
 *
 * The records are what the medical and security records consoles list. Those consoles refuse silicons a login, so a player AI only reads
 * them while a human has left one logged in; the tools skip that step and give the same fields. Not offered to the model itself.
 */
/datum/ai_api_tool/awareness/records

/// Returns an error result if the records cannot be read right now, else null.
/datum/ai_api_tool/awareness/records/proc/get_unavailable(datum/ai_api_brain/brain)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error(missing_body_text)
	var/problem = get_problem(ai, need_eye = FALSE)
	if(problem)
		return error(problem)
	if(!GLOB.manifest || !length(GLOB.manifest.general))
		return error("There are no crew records yet. Try again after crew have joined.")
	return null

/// Returns player-written text that is safe to show the model, cut to max_length. Empty text becomes "none".
/datum/ai_api_tool/awareness/records/proc/clean(datum/ai_api_brain/brain, text, max_length = AI_API_RECORD_MAX_TEXT_LENGTH)
	var/datum/ai_api_brain/silicon/silicon_brain = brain
	var/cleaned = trim(silicon_brain.escape_untrusted_text(text, max_length))
	return length(cleaned) ? cleaned : AI_API_RECORD_NONE

/// Returns the records whose name is the query, else those starting with it, else those containing it.
/datum/ai_api_tool/awareness/records/proc/match_records(query)
	var/lowered = lowertext(query)
	var/list/exact = list()
	var/list/prefixed = list()
	var/list/containing = list()
	for(var/datum/record/crew/record as anything in GLOB.manifest.general)
		var/position = findtext(lowertext("[record.name]"), lowered)
		if(lowertext("[record.name]") == lowered)
			exact += record
		else if(position == 1)
			prefixed += record
		else if(position)
			containing += record
	if(length(exact))
		return exact
	return length(prefixed) ? prefixed : containing

/// Returns the names of records that share a word with the query, escaped, for an unknown name error. Falls back to the first names on the manifest.
/datum/ai_api_tool/awareness/records/proc/get_close_names(datum/ai_api_brain/brain, query)
	var/list/names = list()
	for(var/token in splittext(lowertext(query), " "))
		if(length(token) < AI_API_RECORD_MIN_TOKEN_LENGTH)
			continue
		for(var/datum/record/crew/record as anything in GLOB.manifest.general)
			if(findtext(lowertext("[record.name]"), token))
				names |= clean(brain, record.name, AI_API_RECORD_MAX_SHORT_LENGTH)
	return length(names) ? names : get_names(brain)

/// Returns the escaped name of every record, in manifest order.
/datum/ai_api_tool/awareness/records/proc/get_names(datum/ai_api_brain/brain)
	var/list/names = list()
	for(var/datum/record/crew/record as anything in GLOB.manifest.general)
		names += clean(brain, record.name, AI_API_RECORD_MAX_SHORT_LENGTH)
	return names

/// Returns "name (rank)" for each record, escaped and joined, for a list of choices.
/datum/ai_api_tool/awareness/records/proc/list_records(datum/ai_api_brain/brain, list/records, max_listed)
	var/list/entries = list()
	for(var/datum/record/crew/record as anything in records)
		if(length(entries) >= max_listed)
			break
		entries += "[clean(brain, record.name, AI_API_RECORD_MAX_SHORT_LENGTH)] ([clean(brain, record.rank, AI_API_RECORD_MAX_SHORT_LENGTH)])"
	var/more = length(records) - length(entries)
	return "[entries.Join(", ")][more > 0 ? ", and [more] more" : ""]"

/// Shows one crew member's general, medical and security record, as the records consoles show it.
/datum/ai_api_tool/awareness/records/crew_record
	name = "crew_record"
	description = "A crew member's record, as the medical and security records consoles show it: species, gender, age, rank, fingerprint, blood type, DNA, health status, disabilities, quirks, medical notes, wanted status, crimes, citations and security notes. Leave name empty to list the names you can look up."

/datum/ai_api_tool/awareness/records/crew_record/build_input_schema()
	return make_schema(list("name" = text_property("The crew member's name. A start of the name works if it is unique. Leave empty to list names.", AI_API_AWARE_MAX_QUERY_LENGTH)))

/datum/ai_api_tool/awareness/records/crew_record/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_tool_result/unavailable = get_unavailable(brain)
	if(unavailable)
		return unavailable
	var/given = input?["name"]
	if(isnull(given) || (istext(given) && !length(trim(given))))
		return success("Records you can look up with crew_record(name): [english_list(get_names(brain))].")
	var/query = get_text_arg(input, "name", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "name", AI_API_AWARE_MAX_QUERY_LENGTH)] Give a crew name, or leave name empty to list them.")
	var/list/matches = match_records(query)
	if(!length(matches))
		return error("No crew record is named \"[clean(brain, query, AI_API_AWARE_MAX_QUERY_LENGTH)]\". Close names: [describe_candidates(get_close_names(brain, query))]. Call crew_record with no name to list them all.")
	var/datum/record/crew/first_match = matches[1]
	if(length(matches) > 1 && lowertext("[first_match.name]") != lowertext(query))
		return error("[length(matches)] records match \"[clean(brain, query, AI_API_AWARE_MAX_QUERY_LENGTH)]\": [list_records(brain, matches, AI_API_AWARE_MAX_CANDIDATES)]. Call crew_record again with the full name.")
	var/list/shown = list()
	for(var/i in 1 to min(length(matches), AI_API_RECORD_MAX_SHOWN))
		shown += describe_record(brain, matches[i])
	return success(shown.Join("\n\n"))

/// Finds crew by one record field, such as species or wanted status.
/datum/ai_api_tool/awareness/records/find_records
	name = "find_records"
	description = "List the crew whose record has a given value, for example field species with value lizard, or field wanted with value Arrest. Only the listed fields can be searched. Use crew_record for the details of one person."

/datum/ai_api_tool/awareness/records/find_records/build_input_schema()
	var/list/properties = list(
		"field" = choice_property("Which record field to search.", AI_API_RECORD_FIELDS),
		"value" = text_property("The value to find, ignoring case: a species, a gender, a blood type, a wanted status (None, Suspected, Arrest, Incarcerated, Parole, Discharged), a physical or mental status. For rank, any part of the rank matches.", AI_API_AWARE_MAX_QUERY_LENGTH),
	)
	return make_schema(properties, list("field", "value"))

/datum/ai_api_tool/awareness/records/find_records/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_tool_result/unavailable = get_unavailable(brain)
	if(unavailable)
		return unavailable
	var/field = get_choice_arg(input, "field", AI_API_RECORD_FIELDS)
	if(!field)
		return error("field must be one of: [english_list(AI_API_RECORD_FIELDS)]. You gave [echo_text(input?["field"])].")
	var/value = get_text_arg(input, "value", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!value)
		return error("[describe_text_arg_problem(input, "value", AI_API_AWARE_MAX_QUERY_LENGTH)] Give the value to look for in [field], for example lizard for species.")
	var/list/matches = list()
	for(var/datum/record/crew/record as anything in GLOB.manifest.general)
		if(field_matches(record, field, value))
			matches += record
	var/shown_value = clean(brain, value, AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!length(matches))
		return success("No crew record has [field] \"[shown_value]\".")
	return success("[length(matches)] with [field] \"[shown_value]\": [list_records(brain, matches, AI_API_RECORD_MAX_FOUND)].")

/// Returns TRUE if the record's value for the field is the wanted value (ignoring case), or for rank contains it.
/datum/ai_api_tool/awareness/records/find_records/proc/field_matches(datum/record/crew/record, field, value)
	var/lowered = lowertext(value)
	var/actual = lowertext(get_field_value(record, field))
	if(field == AI_API_RECORD_FIELD_RANK)
		return !!findtext(actual, lowered)
	return actual == lowered

/// Returns the record's value of a searchable field as text. The switch is the only way a field name reaches the record.
/datum/ai_api_tool/awareness/records/find_records/proc/get_field_value(datum/record/crew/record, field)
	switch(field)
		if(AI_API_RECORD_FIELD_SPECIES)
			return "[record.species]"
		if(AI_API_RECORD_FIELD_RANK)
			return "[record.rank]"
		if(AI_API_RECORD_FIELD_GENDER)
			return "[record.gender]"
		if(AI_API_RECORD_FIELD_BLOOD_TYPE)
			return "[record.blood_type]"
		if(AI_API_RECORD_FIELD_WANTED)
			return "[record.wanted_status]"
		if(AI_API_RECORD_FIELD_PHYSICAL)
			return "[record.physical_status]"
		if(AI_API_RECORD_FIELD_MENTAL)
			return "[record.mental_status]"
	return ""
