/// A species no real crew member has, so the tests do not depend on other records.
#define AI_API_RECORDS_TEST_SPECIES "Testlizard"
/// Name of the record the tests add.
#define AI_API_RECORDS_TEST_NAME "Zed Testrecord"
/// Rank of the record the tests add.
#define AI_API_RECORDS_TEST_RANK "Test Janitor"
/// A name no record has.
#define AI_API_RECORDS_TEST_UNKNOWN "Zed Nobody"

/// Checks the crew record tools against a record the test adds.
/datum/unit_test/ai_api_records
	/// The AI the tools act as.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain
	/// The record the test adds.
	var/datum/record/crew/record

/datum/unit_test/ai_api_records/Run()
	ai = allocate_ai_api_test_ai()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	TEST_ASSERT_NOTNULL(GLOB.manifest, "The crew manifest must exist.")
	record = new /datum/record/crew(name = AI_API_RECORDS_TEST_NAME, species = AI_API_RECORDS_TEST_SPECIES, rank = AI_API_RECORDS_TEST_RANK)
	var/datum/ai_api_tool/awareness/records/crew_record/crew_tool = allocate(/datum/ai_api_tool/awareness/records/crew_record)
	var/datum/ai_api_tool/awareness/records/find_records/find_tool = allocate(/datum/ai_api_tool/awareness/records/find_records)
	check_record_shows_species_and_rank(crew_tool)
	check_unknown_name_gives_hint(crew_tool)
	check_find_by_species(find_tool)

/datum/unit_test/ai_api_records/Destroy()
	QDEL_NULL(record)
	brain?.pawn = null
	return ..()

/// A record shows its species and rank.
/datum/unit_test/ai_api_records/proc/check_record_shows_species_and_rank(datum/ai_api_tool/awareness/records/crew_record/tool)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("name" = AI_API_RECORDS_TEST_NAME))
	TEST_ASSERT(!result.is_error, "crew_record must succeed for a known name but said: [result.text]")
	TEST_ASSERT(findtext(result.text, AI_API_RECORDS_TEST_SPECIES), "The record must show the species: [result.text]")
	TEST_ASSERT(findtext(result.text, AI_API_RECORDS_TEST_RANK), "The record must show the rank: [result.text]")

/// An unknown name is an error that lists close names and says how to list them all.
/datum/unit_test/ai_api_records/proc/check_unknown_name_gives_hint(datum/ai_api_tool/awareness/records/crew_record/tool)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("name" = AI_API_RECORDS_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error, "crew_record must refuse an unknown name.")
	TEST_ASSERT(findtext(result.text, "Close names"), "The error must list close names but said: [result.text]")
	TEST_ASSERT(findtext(result.text, AI_API_RECORDS_TEST_NAME), "The close names must include the record that shares a word: [result.text]")

/// find_records finds crew by species and says when nobody matches.
/datum/unit_test/ai_api_records/proc/check_find_by_species(datum/ai_api_tool/awareness/records/find_records/tool)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("field" = AI_API_RECORD_FIELD_SPECIES, "value" = LOWER_TEXT(AI_API_RECORDS_TEST_SPECIES)))
	TEST_ASSERT(!result.is_error && findtext(result.text, AI_API_RECORDS_TEST_NAME), "find_records must list the record by species but said: [result.text]")
	result = tool.execute(brain, list("field" = "not_a_field", "value" = "x"))
	TEST_ASSERT(result.is_error && findtext(result.text, AI_API_RECORD_FIELD_SPECIES), "An unknown field must be an error that lists the fields: [result.text]")

#undef AI_API_RECORDS_TEST_SPECIES
#undef AI_API_RECORDS_TEST_NAME
#undef AI_API_RECORDS_TEST_RANK
#undef AI_API_RECORDS_TEST_UNKNOWN
