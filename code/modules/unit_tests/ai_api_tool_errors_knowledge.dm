/// Checks that rejected knowledge, reference and speech tool calls give the model an error that says how to fix the call.
/datum/unit_test/ai_api_tool_errors_knowledge

/// Asserts that a tool result is an error whose text contains the hint.
/datum/unit_test/ai_api_tool_errors_knowledge/proc/assert_error_hint(datum/ai_api_tool_result/result, hint, case)
	TEST_ASSERT(result.is_error, "[case]: the call must be an error, got: [result.text]")
	TEST_ASSERT(findtext(result.text, hint), "[case]: the error should contain \"[hint]\", got: [result.text]")

/datum/unit_test/ai_api_tool_errors_knowledge/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	check_skills_and_game_data(brain)
	check_references_and_reminders(brain)
	check_memory()
	check_speech()

/// read_skill, get_game_data and list_subtypes.
/datum/unit_test/ai_api_tool_errors_knowledge/proc/check_skills_and_game_data(datum/ai_api_brain/brain)
	var/datum/ai_api_tool/read_skill/skill_tool = allocate(/datum/ai_api_tool/read_skill)
	assert_error_hint(skill_tool.execute(brain, list("name" = "zzz_no_such_skill")), "Available skills", "unknown skill")
	assert_error_hint(skill_tool.execute(brain, list("name" = "policy")), "Did you mean", "close skill name")
	assert_error_hint(skill_tool.execute(brain, list()), "name is missing", "missing skill name")
	var/datum/ai_api_tool/game_reference/get_game_data/data_tool = allocate(/datum/ai_api_tool/game_reference/get_game_data)
	assert_error_hint(data_tool.execute(brain, list("typepath" = "/obj/not/a/real/type")), "search_game_data", "unknown typepath")
	assert_error_hint(data_tool.execute(brain, list()), "search_game_data", "missing typepath")
	var/datum/ai_api_tool/game_reference/search_game_data/search_tool = allocate(/datum/ai_api_tool/game_reference/search_game_data)
	assert_error_hint(search_tool.execute(brain, list("query" = "crowbar", "category" = "bogus")), "Use one of", "bad category")

/// read_reference and set_reminder.
/datum/unit_test/ai_api_tool_errors_knowledge/proc/check_references_and_reminders(datum/ai_api_brain/brain)
	var/datum/ai_api_tool/reference/read_reference/read_tool = allocate(/datum/ai_api_tool/reference/read_reference)
	assert_error_hint(read_tool.execute(brain, list("ref" = "ref-404")), "open_interface", "expired reference")
	assert_error_hint(read_tool.execute(brain, list()), "ref is missing", "missing reference id")
	var/datum/ai_api_reference_store/store = brain.get_reference_store()
	var/id = store.store("test data", list("a", "b"))
	assert_error_hint(read_tool.execute(brain, list("ref" = id, "start_line" = 99)), "has 2 lines", "start_line past the end")
	assert_error_hint(read_tool.execute(brain, list("ref" = id, "start_line" = -3)), "outside the allowed range", "negative start_line")
	var/datum/ai_api_tool/set_reminder/reminder_tool = allocate(/datum/ai_api_tool/set_reminder)
	assert_error_hint(reminder_tool.execute(brain, list("seconds" = -5, "note" = "x")), "outside the allowed range", "reminder delay out of range")
	assert_error_hint(reminder_tool.execute(brain, list("seconds" = "soon", "note" = "x")), "plain number", "reminder delay not a number")
	assert_error_hint(reminder_tool.execute(brain, list("seconds" = AI_API_MIN_REMINDER_SECONDS)), "note is missing", "reminder note missing")

/// The memory tool's own error texts, through a temporary store.
/datum/unit_test/ai_api_tool_errors_knowledge/proc/check_memory()
	var/datum/ai_api_memory_store/store = new /datum/ai_api_memory_store("data/ai_api/unit_test_memories_errors")
	var/list/result = store.run_command(list("command" = "view", "path" = "/etc/passwd"))
	TEST_ASSERT_FALSE(result[AI_API_MEMORY_RESULT_OK], "A path outside /memories must fail.")
	TEST_ASSERT(findtext(result[AI_API_MEMORY_RESULT_TEXT], "start with /memories") && findtext(result[AI_API_MEMORY_RESULT_TEXT], ".md"), "The invalid path error should explain the allowed form: [result[AI_API_MEMORY_RESULT_TEXT]]")
	result = store.run_command(list("command" = "frobnicate", "path" = "/memories/a.md"))
	TEST_ASSERT_FALSE(result[AI_API_MEMORY_RESULT_OK], "An unknown command must fail.")
	TEST_ASSERT(findtext(result[AI_API_MEMORY_RESULT_TEXT], "Use one of"), "The unknown command error should list the commands: [result[AI_API_MEMORY_RESULT_TEXT]]")
	fdel("data/ai_api/unit_test_memories_errors/")

/// say_radio with an unknown channel and an empty message.
/datum/unit_test/ai_api_tool_errors_knowledge/proc/check_speech()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/ai_brain = allocate(/datum/ai_api_brain/ai)
	ai_brain.pawn = ai
	var/datum/ai_api_tool/silicon_speech/say_radio/radio_tool = allocate(/datum/ai_api_tool/silicon_speech/say_radio)
	assert_error_hint(radio_tool.execute(ai_brain, list("channel" = "Not A Channel", "message" = "hello")), RADIO_CHANNEL_COMMON, "unknown channel lists valid ones")
	assert_error_hint(radio_tool.execute(ai_brain, list("channel" = RADIO_CHANNEL_COMMON, "message" = "   ")), "message is empty", "empty message")
