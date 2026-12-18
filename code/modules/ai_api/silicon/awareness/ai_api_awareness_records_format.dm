/// Returns one record as three short parts: general, medical and security, with the fields the records consoles show.
/datum/ai_api_tool/awareness/records/proc/describe_record(datum/ai_api_brain/brain, datum/record/crew/record)
	var/list/info = record.get_info_list()
	var/list/parts = list(
		describe_general(brain, record, info),
		describe_medical(brain, record, info),
		describe_security(brain, record),
	)
	return parts.Join("\n")

/// Returns the general part: what both consoles show.
/datum/ai_api_tool/awareness/records/proc/describe_general(datum/ai_api_brain/brain, datum/record/crew/record, list/info)
	var/person_name = clean(brain, info["name"], AI_API_RECORD_MAX_SHORT_LENGTH)
	var/rank = clean(brain, info["rank"], AI_API_RECORD_MAX_SHORT_LENGTH)
	var/species = clean(brain, info["species"], AI_API_RECORD_MAX_SHORT_LENGTH)
	var/gender = clean(brain, info["gender"], AI_API_RECORD_MAX_SHORT_LENGTH)
	var/fingerprint = clean(brain, record.fingerprint, AI_API_RECORD_MAX_SHORT_LENGTH)
	return "[person_name] ([rank]): species [species], gender [gender], age [clean(brain, info["age"], AI_API_RECORD_MAX_SHORT_LENGTH)], fingerprint [fingerprint]."

/// Returns the medical part: what the medical records console shows.
/datum/ai_api_tool/awareness/records/proc/describe_medical(datum/ai_api_brain/brain, datum/record/crew/record, list/info)
	var/list/fields = list(
		"blood type [clean(brain, info["blood_type"], AI_API_RECORD_MAX_SHORT_LENGTH)]",
		"DNA [clean(brain, info["dna"], AI_API_RECORD_MAX_SHORT_LENGTH)]",
		"physical status [clean(brain, info["physical_status"], AI_API_RECORD_MAX_SHORT_LENGTH)]",
		"mental status [clean(brain, info["mental_status"], AI_API_RECORD_MAX_SHORT_LENGTH)]",
		"minor disabilities: [clean(brain, info["minor_disabilities"])]",
		"major disabilities: [clean(brain, info["major_disabilities"])]",
		"quirks: [clean(brain, info["quirk_notes"])]",
		"medical notes: [describe_medical_notes(brain, info["medical_notes"])]",
	)
	return "Medical: [fields.Join("; ")]."

/// Returns the medical notes of a record's info list as text.
/datum/ai_api_tool/awareness/records/proc/describe_medical_notes(datum/ai_api_brain/brain, list/notes)
	if(!length(notes))
		return AI_API_RECORD_NONE
	var/list/entries = list()
	for(var/list/note in notes)
		if(length(entries) >= AI_API_RECORD_MAX_ENTRIES)
			break
		entries += "[clean(brain, note["content"])] (by [clean(brain, note["author"], AI_API_RECORD_MAX_SHORT_LENGTH)], [clean(brain, note["time"], AI_API_RECORD_MAX_SHORT_LENGTH)])"
	return entries.Join(" | ")

/// Returns the security part: what the security records console shows.
/datum/ai_api_tool/awareness/records/proc/describe_security(datum/ai_api_brain/brain, datum/record/crew/record)
	var/list/fields = list(
		"wanted status [clean(brain, record.wanted_status, AI_API_RECORD_MAX_SHORT_LENGTH)]",
		"crimes: [describe_crimes(brain, record.crimes)]",
		"citations: [describe_crimes(brain, record.citations)]",
		"security note: [clean(brain, record.security_note)]",
	)
	return "Security: [fields.Join("; ")]."

/// Returns crimes or citations as text. Voided entries are marked, as the console marks them.
/datum/ai_api_tool/awareness/records/proc/describe_crimes(datum/ai_api_brain/brain, list/crimes)
	if(!length(crimes))
		return AI_API_RECORD_NONE
	var/list/entries = list()
	for(var/datum/crime_record/crime as anything in crimes)
		if(length(entries) >= AI_API_RECORD_MAX_ENTRIES)
			break
		entries += describe_crime(brain, crime)
	var/more = length(crimes) - length(entries)
	return "[entries.Join(" | ")][more > 0 ? " | and [more] more" : ""]"

/// Returns one crime or citation as text: name, details, author and time, a fine for a citation, and whether it was voided.
/datum/ai_api_tool/awareness/records/proc/describe_crime(datum/ai_api_brain/brain, datum/crime_record/crime)
	var/text = "[clean(brain, crime.name, AI_API_RECORD_MAX_SHORT_LENGTH)]: [clean(brain, crime.details)] (by [clean(brain, crime.author, AI_API_RECORD_MAX_SHORT_LENGTH)], [clean(brain, crime.time, AI_API_RECORD_MAX_SHORT_LENGTH)]"
	if(istype(crime, /datum/crime_record/citation))
		var/datum/crime_record/citation/citation = crime
		text += ", fine [citation.fine]cr, paid [citation.paid]cr"
	if(!crime.valid)
		text += ", VOIDED"
	return "[text])"
