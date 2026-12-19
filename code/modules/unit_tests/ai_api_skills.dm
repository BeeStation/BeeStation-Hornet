/// Name that must not exist as a skill.
#define AI_API_TEST_UNKNOWN_SKILL "no_such_skill"
/// Name that tries to climb out of the skill directory.
#define AI_API_TEST_TRAVERSAL_SKILL "../../config/config"

/// Checks that every skill file parses and is findable by name.
/datum/unit_test/ai_api_skills_parse

/datum/unit_test/ai_api_skills_parse/Run()
	var/datum/ai_api_skill_library/library = GLOB.ai_api_skill_library
	for(var/error_text in library.load_errors)
		TEST_FAIL(error_text)
	for(var/file_name in flist(AI_API_SKILL_DIRECTORY))
		if(!library.is_skill_file_name(file_name))
			continue
		var/expected_name = copytext(file_name, 1, length(file_name) - length(AI_API_SKILL_EXTENSION) + 1)
		var/datum/ai_api_skill/skill = library.skills_by_name[expected_name]
		TEST_ASSERT_NOTNULL(skill, "Skill file [file_name] was not loaded.")
		TEST_ASSERT_EQUAL(skill?.name, expected_name, "Skill file [file_name] has a name that does not match the file name.")
		TEST_ASSERT(length(skill?.description), "Skill file [file_name] has no description.")
		TEST_ASSERT(length(skill?.body), "Skill file [file_name] has no body.")
	TEST_ASSERT_NOTNULL(library.skills_by_name["silicon_policy"], "The silicon policy skill is missing.")

/// Checks that the parser rejects bad files.
/datum/unit_test/ai_api_skills_reject_bad_files

/datum/unit_test/ai_api_skills_reject_bad_files/Run()
	var/datum/ai_api_skill_library/library = new
	var/starting_errors = length(library.load_errors)
	TEST_ASSERT_NOTNULL(library.parse_skill("name: good\ndescription: A test.\naudience: both\n---\nBody.", "good"), "A valid skill was rejected.")
	TEST_ASSERT_NULL(library.parse_skill("name: other\ndescription: A test.\naudience: both\n---\nBody.", "good"), "A skill whose name does not match its file was accepted.")
	TEST_ASSERT_NULL(library.parse_skill("name: good\naudience: both\n---\nBody.", "good"), "A skill without a description was accepted.")
	TEST_ASSERT_NULL(library.parse_skill("name: good\ndescription: A test.\n---\nBody.", "good"), "A skill without an audience was accepted.")
	TEST_ASSERT_NULL(library.parse_skill("name: good\ndescription: A test.\naudience: both\nBody.", "good"), "A skill without a header end line was accepted.")
	TEST_ASSERT_NULL(library.parse_skill("name: Bad Name\ndescription: A test.\naudience: both\n---\nBody.", "Bad Name"), "A skill with an invalid name was accepted.")
	TEST_ASSERT_EQUAL(length(library.load_errors), starting_errors + 5, "Each rejected skill should record one error.")
	qdel(library)

/// Checks that unknown names are rejected and the index is stable.
/datum/unit_test/ai_api_skills_lookup

/datum/unit_test/ai_api_skills_lookup/Run()
	var/datum/ai_api_skill_library/library = GLOB.ai_api_skill_library
	TEST_ASSERT_NULL(library.get_skill_body(AI_API_TEST_UNKNOWN_SKILL), "An unknown skill name returned a body.")
	TEST_ASSERT_NULL(library.get_skill_body(AI_API_TEST_TRAVERSAL_SKILL), "A path-like skill name returned a body.")
	TEST_ASSERT_NULL(library.get_skill_body(null), "A null skill name returned a body.")

	var/datum/ai_api_tool/read_skill/reader = new
	var/datum/ai_api_tool_result/result = reader.execute(null, list("name" = AI_API_TEST_TRAVERSAL_SKILL))
	TEST_ASSERT(result.is_error, "read_skill accepted a path-like name.")
	result = reader.execute(null, list("name" = list("a")))
	TEST_ASSERT(result.is_error, "read_skill accepted a list as the name.")
	result = reader.execute(null, list("name" = "silicon_policy"))
	TEST_ASSERT(!result.is_error && length(result.text), "read_skill could not read the silicon policy.")
	TEST_ASSERT(length(result.text) <= AI_API_SKILL_MAX_RESULT + length("\n(truncated)"), "read_skill returned more than the size cap.")
	qdel(reader)

	var/list/names = library.get_skill_names()
	var/list/sorted_names = sort_list(names.Copy())
	for(var/i in 1 to length(names))
		TEST_ASSERT_EQUAL(names[i], sorted_names[i], "Skill names are not sorted, which would break the prompt cache.")
	TEST_ASSERT_EQUAL(library.get_index_text(AI_API_SKILL_AUDIENCE_AI), library.get_index_text(AI_API_SKILL_AUDIENCE_AI), "The index text changed between calls.")
	TEST_ASSERT(!findtext(library.get_index_text(AI_API_SKILL_AUDIENCE_AI), "borg_lights:"), "A cyborg skill is in the AI index.")
	TEST_ASSERT(!findtext(library.get_index_text(AI_API_SKILL_AUDIENCE_CYBORG), "malfunction:"), "An AI skill is in the cyborg index.")
	TEST_ASSERT(findtext(library.get_index_text(AI_API_SKILL_AUDIENCE_CYBORG), "silicon_policy:"), "A shared skill is missing from the cyborg index.")

#undef AI_API_TEST_UNKNOWN_SKILL
#undef AI_API_TEST_TRAVERSAL_SKILL
