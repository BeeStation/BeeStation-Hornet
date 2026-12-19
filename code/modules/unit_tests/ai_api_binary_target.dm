/// Name of the second test cyborg. It shares its first word with the first one.
#define AI_API_BINARY_TARGET_TEST_BORG_NAME "Quasar 9"

/// The tool refuses a Binary line without to, and matches names loosely but never guesses between two silicons.
/datum/unit_test/ai_api_binary/target_names
	/// A second cyborg that no brain plays.
	var/mob/living/silicon/robot/second_robot

/datum/unit_test/ai_api_binary/target_names/Run()
	. = ..()
	second_robot = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	second_robot.real_name = AI_API_BINARY_TARGET_TEST_BORG_NAME
	var/datum/ai_api_tool/silicon_speech/say_radio/tool = allocate(/datum/ai_api_tool/silicon_speech/say_radio)
	check_required(tool)
	check_matching(tool)
	check_ai_alias(tool)

/// No to is an error that lists the names, and nothing is said or woken.
/datum/unit_test/ai_api_binary/target_names/proc/check_required(datum/ai_api_tool/silicon_speech/say_radio/tool)
	var/datum/ai_api_tool_result/missing = tool.execute(ai_brain, list("channel" = AI_API_BINARY_CHANNEL, "message" = "Report."))
	TEST_ASSERT(missing.is_error && findtext(missing.text, robot.real_name) && findtext(missing.text, AI_API_BINARY_TARGET_ALL), "A Binary line without to lists the names and all, got: [missing.text]")
	var/datum/ai_api_tool_result/blank = tool.execute(ai_brain, list("channel" = AI_API_BINARY_CHANNEL, "message" = "Report.", "to" = "  "))
	TEST_ASSERT(blank.is_error, "A blank to is refused.")
	var/datum/ai_api_tool_result/other_channel = tool.execute(ai_brain, list("channel" = RADIO_CHANNEL_COMMON, "message" = "Report."))
	TEST_ASSERT(!other_channel.is_error, "Other channels do not need to, got: [other_channel.text]")
	TEST_ASSERT_EQUAL(length(borg_brain.events), 0, "Refused and non-Binary lines wake no cyborg.")

/// A first word, a prefix and any case reach one silicon; a word two silicons share is refused with both listed.
/datum/unit_test/ai_api_binary/target_names/proc/check_matching(datum/ai_api_tool/silicon_speech/say_radio/tool)
	var/datum/ai_api_tool_result/exact = tool.execute(ai_brain, list("channel" = AI_API_BINARY_CHANNEL, "message" = "Report.", "to" = LOWER_TEXT(AI_API_BINARY_TARGET_TEST_BORG_NAME)))
	TEST_ASSERT(!exact.is_error, "An exact name in any case works, got: [exact.text]")
	TEST_ASSERT_EQUAL(length(borg_brain.events), 1, "The linked AI's order wakes its cyborg whoever it names.")
	var/datum/ai_api_tool_result/shared = tool.execute(ai_brain, list("channel" = AI_API_BINARY_CHANNEL, "message" = "Report.", "to" = "Quasar"))
	TEST_ASSERT(shared.is_error && findtext(shared.text, robot.real_name) && findtext(shared.text, AI_API_BINARY_TARGET_TEST_BORG_NAME), "A shared first word lists both names, got: [shared.text]")
	TEST_ASSERT_EQUAL(length(ai_api_match_binary_targets(ai_api_get_binary_targets(ai), "Quasar 44")), 1, "A prefix of one name matches it alone.")
	TEST_ASSERT_EQUAL(length(ai_api_match_binary_targets(ai_api_get_binary_targets(ai), "Quasar 9")), 1, "An exact name wins over longer names it starts.")

/// The name of the AI's model reaches the AI, also when it is renamed, and the first word of a name does too.
/datum/unit_test/ai_api_binary/target_names/proc/check_ai_alias(datum/ai_api_tool/silicon_speech/say_radio/tool)
	robot.ai_api_brain = borg_brain
	ai.real_name = "Meridian"
	var/before = length(ai_brain.events)
	var/datum/ai_api_tool_result/by_model = tool.execute(borg_brain, list("channel" = AI_API_BINARY_CHANNEL, "message" = "Done.", "to" = SSai_api.get_model_display_name(SSai_api.model)))
	TEST_ASSERT(!by_model.is_error, "The model name reaches the AI, got: [by_model.text]")
	TEST_ASSERT_EQUAL(length(ai_brain.events), before + 1, "A line to the AI by its model name wakes it.")
	var/datum/ai_api_tool_result/by_prefix = tool.execute(borg_brain, list("channel" = AI_API_BINARY_CHANNEL, "message" = "Done.", "to" = "meri"))
	TEST_ASSERT(!by_prefix.is_error, "A prefix of the AI's name reaches it, got: [by_prefix.text]")
	robot.ai_api_brain = null

/// A line addressed to one silicon is not queued for another Claude brain, and a line to all is queued for every one.
/datum/unit_test/ai_api_binary/target_delivery

/datum/unit_test/ai_api_binary/target_delivery/Run()
	. = ..()
	GLOB.ai_api_binary_route = new /datum/ai_api_binary_route(stranger, "Meridian")
	borg_brain.hear_binary(stranger, "For someone else.")
	GLOB.ai_api_binary_route = null
	TEST_ASSERT_EQUAL(length(borg_brain.events), 0, "A line for another silicon never reaches the cyborg brain's events.")
	GLOB.ai_api_binary_route = new /datum/ai_api_binary_route(stranger, AI_API_BINARY_TARGET_ALL)
	borg_brain.hear_binary(stranger, "For everyone.")
	ai_brain.hear_binary(stranger, "For everyone.")
	GLOB.ai_api_binary_route = null
	TEST_ASSERT_EQUAL(length(borg_brain.events), 1, "A line for all wakes the cyborg brain.")
	TEST_ASSERT_EQUAL(length(ai_brain.events), 1, "A line for all wakes the AI brain.")

/// bot_command says a cyborg is not a bot and where to go instead.
/datum/unit_test/ai_api_bot_command_cyborg

/datum/unit_test/ai_api_bot_command_cyborg/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/mob/living/silicon/robot/robot = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	robot.real_name = AI_API_BINARY_TARGET_TEST_BORG_NAME
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	var/datum/ai_api_tool/awareness/bots/bot_command/tool = allocate(/datum/ai_api_tool/awareness/bots/bot_command)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("bot" = AI_API_BINARY_TARGET_TEST_BORG_NAME, "command" = AI_API_BOT_COMMAND_SUMMON, "destination" = "camera"))
	TEST_ASSERT(result.is_error && findtext(result.text, "cyborg") && findtext(result.text, "assign_job") && findtext(result.text, "Binary"), "A cyborg's name must be answered with where to go instead, got: [result.text]")
	brain.pawn = null

#undef AI_API_BINARY_TARGET_TEST_BORG_NAME
