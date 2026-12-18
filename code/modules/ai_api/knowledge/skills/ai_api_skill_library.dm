/// The skill library. Holds every skill by name; model input is only ever used as a key into this list.
GLOBAL_DATUM_INIT(ai_api_skill_library, /datum/ai_api_skill_library, new)

/**
 * Reads the skill files in strings/ai_api/skills/ once, at world start.
 *
 * Each file starts with a "name: <snake_case>" line and a "description: <one line>" line, then a line
 * holding only "---", then the body. The name must match the file name. The silicon policy text file
 * is offered as the "silicon_policy" skill too, so its text lives in one place.
 */
/datum/ai_api_skill_library
	/// Skills by name.
	var/list/datum/ai_api_skill/skills_by_name = list()
	/// Skill names, sorted. Cached so the index text is identical on every request.
	var/list/skill_names = list()
	/// Problems found while loading, as text. Checked by the unit tests.
	var/list/load_errors = list()
	/// The index text, built once.
	var/index_text = ""

/datum/ai_api_skill_library/New()
	. = ..()
	load_skill_files()
	load_policy_skill()
	skill_names = sort_list(assoc_to_keys(skills_by_name))
	index_text = build_index_text()

/// Reads every skill file in the skill directory. File names come from flist(), never from the model.
/datum/ai_api_skill_library/proc/load_skill_files()
	for(var/file_name in flist(AI_API_SKILL_DIRECTORY))
		if(!is_skill_file_name(file_name))
			continue
		var/expected_name = copytext(file_name, 1, length(file_name) - length(AI_API_SKILL_EXTENSION) + 1)
		var/datum/ai_api_skill/skill = parse_skill(file2text("[AI_API_SKILL_DIRECTORY][file_name]"), expected_name)
		if(skill)
			skills_by_name[skill.name] = skill

/// Returns TRUE if the name from flist() is a skill file rather than a folder or another kind of file.
/datum/ai_api_skill_library/proc/is_skill_file_name(file_name)
	var/extension_length = length(AI_API_SKILL_EXTENSION)
	if(length(file_name) <= extension_length)
		return FALSE
	return copytext(file_name, length(file_name) - extension_length + 1) == AI_API_SKILL_EXTENSION

/// Offers the silicon policy text file as a skill, unless a skill file already has that name.
/datum/ai_api_skill_library/proc/load_policy_skill()
	if(AI_API_SILICON_POLICY_SKILL in skills_by_name)
		return
	var/policy_text = file2text(AI_API_SILICON_POLICY_FILE)
	if(!length(policy_text))
		load_errors += "Missing or empty [AI_API_SILICON_POLICY_FILE]."
		return
	skills_by_name[AI_API_SILICON_POLICY_SKILL] = new /datum/ai_api_skill(AI_API_SILICON_POLICY_SKILL, AI_API_SILICON_POLICY_DESCRIPTION, trim(replacetext(policy_text, ascii2text(13), "")))

/**
 * Parses the text of a skill file. Returns the skill, or null after recording the problem in load_errors.
 *
 * Arguments:
 * * text - the file contents
 * * expected_name - the file name without extension, which the skill's name must equal
 */
/datum/ai_api_skill_library/proc/parse_skill(text, expected_name)
	text = replacetext(text, ascii2text(13), "")
	var/header_end = findtext(text, AI_API_SKILL_HEADER_END)
	if(!header_end)
		return fail_parse(expected_name, "no line with only --- after the header.")
	var/list/header = parse_header(copytext(text, 1, header_end))
	var/skill_name = header["name"]
	var/description = header["description"]
	if(skill_name != expected_name)
		return fail_parse(expected_name, "name \"[skill_name]\" does not match the file name.")
	if(!is_valid_name(skill_name))
		return fail_parse(expected_name, "name must be lowercase letters, digits and underscores, starting with a letter.")
	if(!length(description) || length(description) > AI_API_SKILL_MAX_DESCRIPTION)
		return fail_parse(expected_name, "description must be 1 to [AI_API_SKILL_MAX_DESCRIPTION] characters.")
	var/body = trim(copytext(text, header_end + length(AI_API_SKILL_HEADER_END)))
	if(!length(body))
		return fail_parse(expected_name, "the body is empty.")
	return new /datum/ai_api_skill(skill_name, description, body)

/// Returns the "key: value" lines of a header as an assoc list with lowercase keys.
/datum/ai_api_skill_library/proc/parse_header(header_text)
	var/list/values = list()
	for(var/line in splittext(header_text, "\n"))
		var/separator = findtext(line, ":")
		if(!separator)
			continue
		values[LOWER_TEXT(trim(copytext(line, 1, separator)))] = trim(copytext(line, separator + 1))
	return values

/// Returns TRUE if the name is snake_case.
/datum/ai_api_skill_library/proc/is_valid_name(skill_name)
	// Not static: the library loads during global init, before static vars of procs are set up.
	var/regex/name_regex = regex(@"^[a-z][a-z0-9_]*$")
	return istext(skill_name) && name_regex.Find(skill_name) != 0

/// Records a parse problem and returns null.
/datum/ai_api_skill_library/proc/fail_parse(expected_name, reason)
	var/message = "Skill file \"[expected_name]\": [reason]"
	load_errors += message
	log_world("AI API skill library: [message]")
	return null

/// Builds the sorted "name: description" lines.
/datum/ai_api_skill_library/proc/build_index_text()
	var/list/lines = list()
	for(var/skill_name in skill_names)
		var/datum/ai_api_skill/skill = skills_by_name[skill_name]
		lines += "[skill.name]: [skill.description]"
	return lines.Join("\n")

/// Returns the compact index, one "name: description" line per skill, sorted by name. Identical on every call.
/datum/ai_api_skill_library/proc/get_index_text()
	return index_text

/// Returns the sorted skill names. Do not modify the returned list.
/datum/ai_api_skill_library/proc/get_skill_names()
	return skill_names

/// Returns the body of the named skill, cut to AI_API_SKILL_MAX_RESULT characters, or null if there is no such skill.
/datum/ai_api_skill_library/proc/get_skill_body(skill_name)
	if(!istext(skill_name) || !(skill_name in skills_by_name))
		return null
	var/datum/ai_api_skill/skill = skills_by_name[skill_name]
	if(length(skill.body) <= AI_API_SKILL_MAX_RESULT)
		return skill.body
	return "[copytext(skill.body, 1, AI_API_SKILL_MAX_RESULT + 1)]\n(truncated)"
