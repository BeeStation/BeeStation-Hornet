/// Checks that saved references can be searched and read in parts, and that the store stays bounded.
/datum/unit_test/ai_api_references

/datum/unit_test/ai_api_references/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	var/list/lines = list()
	for(var/i in 1 to 250)
		lines += "crew\[[i]].name = Person [i]"
	var/datum/ai_api_reference_store/store = brain.get_reference_store()
	var/id = store.store("test data", lines)
	TEST_ASSERT_EQUAL(id, "ref-1", "The first reference should be ref-1.")

	var/datum/ai_api_tool/reference/search_reference/search = allocate(/datum/ai_api_tool/reference/search_reference)
	var/datum/ai_api_tool_result/result = search.execute(brain, list("ref" = id, "query" = "person 42"))
	TEST_ASSERT(!result.is_error, "Searching a live reference should work.")
	TEST_ASSERT(findtext(result.text, "42: crew\[42].name = Person 42"), "Search should give the line number of the match.")
	result = search.execute(brain, list("ref" = id, "query" = "Person"))
	TEST_ASSERT(findtext(result.text, "more matches"), "Search results should be capped.")

	var/datum/ai_api_tool/reference/read_reference/read = allocate(/datum/ai_api_tool/reference/read_reference)
	result = read.execute(brain, list("ref" = id, "start_line" = 100, "line_count" = 3))
	TEST_ASSERT(!result.is_error, "Reading a live reference should work.")
	TEST_ASSERT(findtext(result.text, "lines 100-102 of 250"), "Read should report the range it returned.")
	TEST_ASSERT(!findtext(result.text, "103: "), "Read should not return more lines than asked for.")
	result = read.execute(brain, list("ref" = id, "start_line" = 251))
	TEST_ASSERT(result.is_error, "Reading past the end should fail.")
	result = read.execute(brain, list("ref" = "ref-99"))
	TEST_ASSERT(result.is_error, "An unknown reference should fail.")

	for(var/i in 1 to AI_API_REFERENCE_MAX_STORED)
		store.store("filler", list("x"))
	TEST_ASSERT_NULL(store.get(id), "Storing past the cap should drop the oldest reference.")
	TEST_ASSERT_EQUAL(length(store.get_ids()), AI_API_REFERENCE_MAX_STORED, "The store should hold at most the cap.")

	var/datum/ai_api_reference/newest = store.get(store.get_ids()[1])
	newest.expires_at = world.time - 1
	TEST_ASSERT_NULL(store.get(newest.id), "An expired reference should be gone.")
