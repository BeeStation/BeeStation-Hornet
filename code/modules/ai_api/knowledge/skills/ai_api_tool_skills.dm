// Tools for finding and reading skills.

/// Lists the skills. Out-of-character reference.
/datum/ai_api_tool/list_skills
	name = "list_skills"
	description = "List the reference documents (skills) you can read with read_skill, each with a line saying when to read it."

/datum/ai_api_tool/list_skills/execute(datum/ai_api_brain/brain, list/input)
	var/index = GLOB.ai_api_skill_library.get_index_text()
	if(!length(index))
		return error("There are no skills.")
	return success(index)

/// Returns the text of one skill. Out-of-character reference.
/datum/ai_api_tool/read_skill
	name = "read_skill"
	description = "Read a reference document about the game, your abilities or your role. Use list_skills to see what exists."

/datum/ai_api_tool/read_skill/build_input_schema()
	var/list/names = GLOB.ai_api_skill_library.get_skill_names()
	var/list/name_property = length(names) ? choice_property("Name of the skill.", names.Copy()) : text_property("Name of the skill.", AI_API_SKILL_MAX_DESCRIPTION)
	return make_schema(list("name" = name_property), list("name"))

/datum/ai_api_tool/read_skill/execute(datum/ai_api_brain/brain, list/input)
	var/list/names = GLOB.ai_api_skill_library.get_skill_names()
	var/skill_name = get_choice_arg(input, "name", names)
	if(!skill_name)
		return error("Unknown skill. Available skills: [english_list(names)].")
	return success(GLOB.ai_api_skill_library.get_skill_body(skill_name))
