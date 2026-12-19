/// Checks that every cyborg action tool refuses a cyborg with an empty battery, and says who can help.
/datum/unit_test/ai_api_cyborg_tools_refuse_without_charge

/datum/unit_test/ai_api_cyborg_tools_refuse_without_charge/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	borg.cell.charge = 0
	for(var/tool_type in subtypesof(/datum/ai_api_tool/borg_action))
		var/datum/ai_api_tool/borg_action/tool = allocate(tool_type)
		if(!tool.name)
			continue // Abstract bases such as the shared surgery tool are never offered to the model.
		var/datum/ai_api_tool_result/result = tool.execute(brain, list())
		TEST_ASSERT(result.is_error, "[tool.name] must refuse a cyborg with no charge.")
		TEST_ASSERT(findtext(result.text, "recharge you"), "[tool.name] must say that someone else has to recharge the cyborg, got: [result.text]")
		TEST_ASSERT(findtext(result.text, "binary"), "[tool.name] must tell the cyborg to ask its AI on binary, got: [result.text]")
	ai_api_detach_cyborg_controller(borg)

/// Checks that an unknown name, a missing argument and a bad number each get an error that says how to fix the call.
/datum/unit_test/ai_api_cyborg_tools_explain_rejections

/datum/unit_test/ai_api_cyborg_tools_explain_rejections/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg

	var/datum/ai_api_tool/borg_action/follow/follow_tool = allocate(/datum/ai_api_tool/borg_action/follow)
	var/datum/ai_api_tool_result/unknown_result = follow_tool.execute(brain, list("name" = "zzzz"))
	TEST_ASSERT(unknown_result.is_error && findtext(unknown_result.text, "zzzz") && findtext(unknown_result.text, "cyborg_look"), "An unknown name must be echoed and point to cyborg_look, got: [unknown_result.text]")
	var/datum/ai_api_tool_result/missing_result = follow_tool.execute(brain, list())
	TEST_ASSERT(missing_result.is_error && findtext(missing_result.text, "name is missing"), "A missing argument must be named, got: [missing_result.text]")

	var/datum/ai_api_tool/borg_action/wait/wait_tool = allocate(/datum/ai_api_tool/borg_action/wait)
	var/datum/ai_api_tool_result/wait_result = wait_tool.execute(brain, list("seconds" = AI_API_BORG_WAIT_MAX_SECONDS + 1))
	TEST_ASSERT(wait_result.is_error && findtext(wait_result.text, "[AI_API_BORG_WAIT_MAX_SECONDS]"), "An out of range wait must give the allowed range, got: [wait_result.text]")

	var/datum/ai_api_tool/borg_action/select_tool/select_tool = allocate(/datum/ai_api_tool/borg_action/select_tool)
	var/datum/ai_api_tool_result/select_result = select_tool.execute(brain, list("item" = "zzzz"))
	TEST_ASSERT(select_result.is_error && findtext(select_result.text, "cyborg_status"), "An unknown module item must point to cyborg_status, got: [select_result.text]")

	var/datum/ai_api_tool/borg_action/use_tool_on/use_tool = allocate(/datum/ai_api_tool/borg_action/use_tool_on)
	var/datum/ai_api_tool_result/use_result = use_tool.execute(brain, list("target" = "zzzz"))
	TEST_ASSERT(use_result.is_error && findtext(use_result.text, "cyborg_select_tool"), "Using with no active item must point to cyborg_select_tool, got: [use_result.text]")
	ai_api_detach_cyborg_controller(borg)

/// Checks that the result of a task that fails says why and what to try next.
/datum/unit_test/ai_api_cyborg_failed_task_results

/datum/unit_test/ai_api_cyborg_failed_task_results/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_attach_cyborg_controller(borg)
	var/mob/living/target = allocate(/mob/living/carbon/human/consistent, get_step(borg, EAST))
	TEST_ASSERT(controller.start_task(AI_API_BORG_TASK_FOLLOW, target, "Following Bob", "Stopped.", 0), "Following a real mob must start.")
	controller.fail_task("Lost sight of Bob for 5 seconds. Use cyborg_search to find them, or cyborg_follow.")
	var/follow_result = controller.take_last_result()
	TEST_ASSERT(findtext(follow_result, "Failed: Following Bob") && findtext(follow_result, "cyborg_search"), "A failed follow must say what failed and what to do, got: [follow_result]")
	TEST_ASSERT(findtext(controller.get_blocked_reason(AI_API_BORG_TASK_MOVE), "cyborg_door_control"), "A blocked move must suggest another destination or a door.")
	for(var/kind in AI_API_BORG_ALL_TASK_KINDS)
		TEST_ASSERT(length(controller.get_blocked_reason(kind)), "[kind] must have a failure explanation.")
	ai_api_detach_cyborg_controller(borg)
