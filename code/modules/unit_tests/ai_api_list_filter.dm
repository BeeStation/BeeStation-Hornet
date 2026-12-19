/// A filter that answers from a fixed reply instead of calling the API.
/datum/ai_api_list_filter/fake
	/// Reply to give, or null to fail.
	var/fake_reply

/datum/ai_api_list_filter/fake/fetch_reply(goal, list/candidates)
	if(isnull(fake_reply))
		failure_reason = "fake failure"
	return fake_reply

/// Returns count lines named "entry 1" and so on.
/datum/unit_test/proc/make_filter_lines(count)
	var/list/lines = list()
	for(var/i in 1 to count)
		lines += "entry [i]"
	return lines

/// Checks that only whole numbers in range are read, in the order given, and the original lines come back.
/datum/unit_test/ai_api_list_filter_picks_lines

/datum/unit_test/ai_api_list_filter_picks_lines/Run()
	var/datum/ai_api_list_filter/fake/filter = new
	filter.fake_reply = "3, 1, 99, abc, 3, 2.5, -4"
	var/list/lines = make_filter_lines(AI_API_FILTER_MIN_ENTRIES + 5)
	var/list/chosen = filter.pick_lines("anything", lines)
	TEST_ASSERT_EQUAL(length(chosen), 2, "Only the numbers 3 and 1 are valid, once each.")
	TEST_ASSERT_EQUAL(chosen[1], "entry 3", "The first pick must be the original third line.")
	TEST_ASSERT_EQUAL(chosen[2], "entry 1", "The second pick must be the original first line.")
	TEST_ASSERT(!filter.failure_reason, "A good reply must not count as a failure.")
	var/list/capped = filter.parse_reply("1 2 3 4 5 6 7 8 9 10 11 12 13", 13)
	TEST_ASSERT_EQUAL(length(capped), AI_API_FILTER_KEEP, "At most AI_API_FILTER_KEEP entries are kept.")

/// Checks that a failed or useless filter gives back the whole list with a note, and a short list is left alone.
/datum/unit_test/ai_api_list_filter_failure_and_short_list

/datum/unit_test/ai_api_list_filter_failure_and_short_list/Run()
	var/datum/ai_api_list_filter/fake/filter = new
	var/list/lines = make_filter_lines(AI_API_FILTER_MIN_ENTRIES + 5)
	var/list/result = filter.pick_lines("anything", lines)
	TEST_ASSERT_EQUAL(length(result), length(lines), "A failed filter must return every line.")
	TEST_ASSERT(findtext(filter.note, "filter unavailable"), "A failed filter must say so.")
	filter.fake_reply = "none of them"
	result = filter.pick_lines("anything", lines)
	TEST_ASSERT_EQUAL(length(result), length(lines), "A reply without numbers must return every line.")
	var/list/short = make_filter_lines(AI_API_FILTER_MIN_ENTRIES)
	filter.fake_reply = "1"
	result = filter.pick_lines("anything", short)
	TEST_ASSERT_EQUAL(length(result), length(short), "A short list must be returned whole.")
	TEST_ASSERT(!filter.note, "A short list must not get a note.")

/// Checks that a cut listing carries the large_search hint, an uncapped one does not, and the cap lifts.
/datum/unit_test/ai_api_list_filter_hint

/datum/unit_test/ai_api_list_filter_hint/Run()
	var/datum/ai_api_tool/large_search/tool = new
	var/list/lines = list("a")
	tool.add_large_search_hint(lines, "crew", 5)
	TEST_ASSERT_EQUAL(length(lines), 2, "A cut listing must get one hint line.")
	TEST_ASSERT(findtext(lines[2], "large_search source=crew") && findtext(lines[2], "5 more not shown"), "The hint must name the tool, the source and the count.")
	TEST_ASSERT_EQUAL(tool.result_cap(7), 7, "A normal call keeps the tool's own cap.")
	tool.uncapped = TRUE
	TEST_ASSERT_EQUAL(tool.result_cap(7), AI_API_FILTER_MAX_CANDIDATES, "An uncapped call lists up to the large search cap.")
	tool.add_large_search_hint(lines, "crew", 5)
	TEST_ASSERT_EQUAL(length(lines), 2, "A listing collected by large_search must not carry the hint.")

/// Checks that large_search refuses a bad source and a missing goal is refused.
/datum/unit_test/ai_api_list_filter_large_search_input

/datum/unit_test/ai_api_list_filter_large_search_input/Run()
	var/datum/ai_api_tool/large_search/tool = new
	var/datum/ai_api_tool_result/result = tool.execute(null, list("goal" = "power", "source" = "nonsense"))
	TEST_ASSERT(result.is_error, "An unknown source must be an error.")
	result = tool.execute(null, list("source" = "crew"))
	TEST_ASSERT(result.is_error, "A missing goal must be an error.")
