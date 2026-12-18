/// Runs a tool of the AI for a test AI with the given input and returns the result.
/datum/unit_test/proc/ai_api_run_silicon_tool(tool_type, list/input, mob/living/silicon/ai/ai)
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	var/datum/ai_api_tool/tool = allocate(tool_type)
	return tool.execute(brain, input)

/// Asserts that a result is an error whose text contains the hint.
/datum/unit_test/proc/ai_api_assert_error_hint(datum/ai_api_tool_result/result, hint, label)
	TEST_ASSERT(result.is_error, "[label] must return an error.")
	TEST_ASSERT(findtext(result.text, hint), "[label] must tell the model how to fix it: expected \"[hint]\" in \"[result.text]\".")

/// Checks that the control tools reject bad arguments with an error that says how to fix them.
/datum/unit_test/ai_api_control_argument_errors

/datum/unit_test/ai_api_control_argument_errors/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/control/door_control, list("action" = "explode", "door" = "x"), ai), "Use one of", "door_control with a bad action")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/control/door_control, list("action" = AI_API_DOOR_OPEN), ai), "look", "door_control without a door")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/control/holopad_project, list(), ai), "look", "holopad_project without a holopad")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/control/set_sensor_hud, list("mode" = "sideways"), ai), "Use one of", "set_sensor_hud with a bad mode")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/control/set_core_display, list("choice" = "no such display"), ai), "Use one of", "set_core_display with a bad display")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/control/set_hologram_appearance, list("choice" = "no such look"), ai), "Use one of", "set_hologram_appearance with a bad look")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/control/call_shuttle, list(), ai), "reason", "call_shuttle without a reason")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/control/radio_settings, list("channel" = "No Such Channel", "enabled" = TRUE), ai), "Use one of", "radio_settings with a bad channel")

/// Checks that the tools that need a state say what to do first.
/datum/unit_test/ai_api_control_state_errors

/datum/unit_test/ai_api_control_state_errors/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/control/holopad_end, list(), ai), "holopad_project", "holopad_end while not projecting")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/control/cancel_shuttle, list(), ai), "recall", "cancel_shuttle without the shuttle on its way")

/// Checks that the bot tools reject bad arguments with an error that says how to fix them.
/datum/unit_test/ai_api_bot_argument_errors

/datum/unit_test/ai_api_bot_argument_errors/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/bots/bot_command, list("command" = AI_API_BOT_COMMAND_TURN_ON), ai), "bot_list", "bot_command without a bot")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/bots/bot_command, list("bot" = "Cleanbot (1)", "command" = "dance"), ai), "Use one of", "bot_command with a bad command")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/awareness/bots/bot_command, list("bot" = "Cleanbot (1)", "command" = AI_API_BOT_COMMAND_TURN_ON), ai), "bot_list", "bot_command with an unknown bot")

/// Checks that the malf tools reject bad arguments with an error that says how to fix them, and never succeed on failure.
/datum/unit_test/ai_api_malf_argument_errors

/datum/unit_test/ai_api_malf_argument_errors/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	ai_api_test_make_malf(ai)
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/malf/use_ability, list(), ai), "malf_status", "malf_use_ability without a name")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/malf/use_ability, list("name" = "No Such Ability"), ai), "You own", "malf_use_ability with an unknown ability")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/malf/buy_module, list(), ai), "malf_list_modules", "malf_buy_module without a name")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/malf/buy_module, list("name" = "No Such Module"), ai), "Some modules", "malf_buy_module with an unknown module")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/malf/hack_apc, list(), ai), "area_name", "malf_hack_apc without an area")
	ai_api_assert_error_hint(ai_api_run_silicon_tool(/datum/ai_api_tool/malf/hack_apc, list("area_name" = "No Such Area"), ai), "Some areas", "malf_hack_apc with an unknown area")
