// Tools for finding and reading skills.

/// Most skill names offered as "did you mean" when read_skill gets an unknown name.
#define AI_API_SKILL_MAX_SUGGESTIONS 5

/// Lists the skills. Out-of-character reference.
/datum/ai_api_tool/list_skills
	name = "list_skills"
	description = "List skill documents for read_skill, each with when to read it."

/datum/ai_api_tool/list_skills/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_brain/silicon/silicon_brain = brain
	var/audience = istype(silicon_brain) ? silicon_brain.get_skill_audience() : AI_API_SKILL_AUDIENCE_AI
	var/index = GLOB.ai_api_skill_library.get_index_text(audience)
	if(!length(index))
		return error("No skills are installed on this server, so there is nothing to read. Carry on without them.")
	return success(index)

/// Returns the text of one skill. Out-of-character reference.
/datum/ai_api_tool/read_skill
	name = "read_skill"
	description = "Read a skill document on the game, your abilities or role. See list_skills."

/datum/ai_api_tool/read_skill/build_input_schema()
	var/list/names = GLOB.ai_api_skill_library.get_skill_names()
	var/list/name_property = length(names) ? choice_property("Skill name.", names.Copy()) : text_property("Skill name.", AI_API_SKILL_MAX_DESCRIPTION)
	return make_schema(list("name" = name_property), list("name"))

/datum/ai_api_tool/read_skill/execute(datum/ai_api_brain/brain, list/input)
	var/list/names = GLOB.ai_api_skill_library.get_skill_names()
	var/skill_name = get_choice_arg(input, "name", names)
	if(!skill_name)
		return error(describe_unknown_skill(input?["name"], names))
	return success(GLOB.ai_api_skill_library.get_skill_body(skill_name))

/// Returns the error text for a skill name that does not exist, listing the closest names or all of them.
/datum/ai_api_tool/read_skill/proc/describe_unknown_skill(requested, list/names)
	if(!istext(requested) || !length(trim(requested)))
		return "name is missing. Give one of: [english_list(names)]."
	var/needle = LOWER_TEXT(trim(requested))
	var/list/close = list()
	for(var/known_name in names)
		if(findtext(known_name, needle) || findtext(needle, known_name))
			close += known_name
	if(length(close) > AI_API_SKILL_MAX_SUGGESTIONS)
		close.len = AI_API_SKILL_MAX_SUGGESTIONS
	if(length(close))
		return "No skill named [echo_text(requested)]. Did you mean: [english_list(close)]? Call list_skills to see all of them."
	return "No skill named [echo_text(requested)]. Available skills: [english_list(names)]."
