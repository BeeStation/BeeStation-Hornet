/// Real file the issue tests write to instead of the real reports.
#define AI_API_ISSUES_TEST_FILE "data/ai_api/unit_test_issues.md"
#define AI_API_ISSUES_TEST_OLD_FILE "data/ai_api/unit_test_issues.old.md"

/// Base for the issue tests: swaps in a log that writes to test files and removes them afterwards.
/datum/unit_test/ai_api_issues
	abstract_type = /datum/unit_test/ai_api_issues
	var/datum/ai_api_issue_log/test_log
	var/datum/ai_api_issue_log/real_log

/datum/unit_test/ai_api_issues/proc/set_up_log()
	fdel(AI_API_ISSUES_TEST_FILE)
	fdel(AI_API_ISSUES_TEST_OLD_FILE)
	real_log = GLOB.ai_api_issue_log
	test_log = new /datum/ai_api_issue_log(AI_API_ISSUES_TEST_FILE, AI_API_ISSUES_TEST_OLD_FILE)
	GLOB.ai_api_issue_log = test_log

/datum/unit_test/ai_api_issues/Destroy()
	GLOB.ai_api_issue_log = real_log
	fdel(AI_API_ISSUES_TEST_FILE)
	fdel(AI_API_ISSUES_TEST_OLD_FILE)
	test_log = null
	return ..()

/// Checks that a report is written with its kind, summary and brain, and the model is told to keep playing.
/datum/unit_test/ai_api_issues/written

/datum/unit_test/ai_api_issues/written/Run()
	set_up_log()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	var/datum/ai_api_tool/report_issue/tool = allocate(/datum/ai_api_tool/report_issue)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("kind" = "tool", "tool" = "air_alarm", "summary" = "scrubber toggle failed", "details" = "Error: nothing changed"))
	TEST_ASSERT(!result.is_error, "A valid report must succeed: [result.text]")
	TEST_ASSERT(findtext(result.text, "Keep playing"), "The result must remind the model to keep playing.")
	var/content = file2text(AI_API_ISSUES_TEST_FILE)
	TEST_ASSERT(findtext(content, "## tool: scrubber toggle failed"), "The file must hold the kind and summary.")
	TEST_ASSERT(findtext(content, "Error: nothing changed") && findtext(content, "air_alarm"), "The file must hold the details and the tool.")
	TEST_ASSERT(findtext(content, "brain: [brain.source_name]"), "The file must name the brain.")

/// Checks that a brain cannot send more than the cap and is told so.
/datum/unit_test/ai_api_issues/capped

/datum/unit_test/ai_api_issues/capped/Run()
	set_up_log()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	var/datum/ai_api_tool/report_issue/tool = allocate(/datum/ai_api_tool/report_issue)
	for(var/i in 1 to AI_API_ISSUES_MAX_PER_BRAIN)
		var/datum/ai_api_tool_result/accepted = tool.execute(brain, list("kind" = "bug", "summary" = "report [i]"))
		TEST_ASSERT(!accepted.is_error, "Report [i] is within the cap and must succeed.")
	var/datum/ai_api_tool_result/refused = tool.execute(brain, list("kind" = "bug", "summary" = "one too many"))
	TEST_ASSERT(refused.is_error && findtext(refused.text, "most allowed"), "A report over the cap must be an error that says so.")
	TEST_ASSERT(!findtext(file2text(AI_API_ISSUES_TEST_FILE), "one too many"), "A refused report must not be written.")

/// Checks that long text is cut, html is removed and newlines are normalised.
/datum/unit_test/ai_api_issues/sanitised

/datum/unit_test/ai_api_issues/sanitised/Run()
	set_up_log()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	var/datum/ai_api_tool/report_issue/tool = allocate(/datum/ai_api_tool/report_issue)
	var/long_text = jointext(new /list(AI_API_ISSUE_MAX_DETAILS * 2), "x")
	tool.execute(brain, list("kind" = "task", "summary" = "<b>bold</b> [long_text]", "details" = "<script>alert(1)</script>line1[ascii2text(13)]\nline2 [long_text]"))
	var/content = file2text(AI_API_ISSUES_TEST_FILE)
	TEST_ASSERT(!findtext(content, "<") && !findtext(content, ">"), "Html must be stripped.")
	TEST_ASSERT(!findtext(content, ascii2text(13)), "Newlines must be normalised.")
	TEST_ASSERT(findtext(content, "bold xxx"), "The text between tags must stay.")
	TEST_ASSERT_EQUAL(length(ai_api_issue_clean_text(long_text, AI_API_ISSUE_MAX_SUMMARY)), AI_API_ISSUE_MAX_SUMMARY, "A summary must be cut to its limit.")
	TEST_ASSERT_EQUAL(length(ai_api_issue_clean_text(long_text, AI_API_ISSUE_MAX_DETAILS, TRUE)), AI_API_ISSUE_MAX_DETAILS, "Details must be cut to their limit.")

/// Checks that a wrong kind or a missing summary is a usage error and writes nothing.
/datum/unit_test/ai_api_issues/bad_input

/datum/unit_test/ai_api_issues/bad_input/Run()
	set_up_log()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	var/datum/ai_api_tool/report_issue/tool = allocate(/datum/ai_api_tool/report_issue)
	var/datum/ai_api_tool_result/bad_kind = tool.execute(brain, list("kind" = "complaint", "summary" = "x"))
	TEST_ASSERT(bad_kind.is_error && findtext(bad_kind.text, "kind must be one of"), "A wrong kind must give a usage error.")
	var/datum/ai_api_tool_result/no_summary = tool.execute(brain, list("kind" = "bug"))
	TEST_ASSERT(no_summary.is_error && findtext(no_summary.text, "summary is required"), "A missing summary must give a usage error.")
	TEST_ASSERT(!fexists(AI_API_ISSUES_TEST_FILE), "Refused reports must write nothing.")

#undef AI_API_ISSUES_TEST_FILE
#undef AI_API_ISSUES_TEST_OLD_FILE
