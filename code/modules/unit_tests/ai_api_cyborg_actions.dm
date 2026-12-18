/// A brain that is always allowed to act, so a tool can run against a cyborg without a request.
/datum/ai_api_brain/borg_action_test_brain

/datum/ai_api_brain/borg_action_test_brain/can_act()
	return TRUE

/// Checks that the cyborg task controller attaches to a cyborg, is not duplicated, and detaches cleanly.
/datum/unit_test/ai_api_cyborg_controller_attach

/datum/unit_test/ai_api_cyborg_controller_attach/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_attach_cyborg_controller(borg)
	TEST_ASSERT(istype(controller), "Attaching must give the cyborg a task controller.")
	TEST_ASSERT_EQUAL(borg.ai_controller, controller, "The controller must be the cyborg's ai_controller.")
	TEST_ASSERT_EQUAL(ai_api_attach_cyborg_controller(borg), controller, "Attaching twice must keep the first controller.")
	TEST_ASSERT_EQUAL(controller.get_task_text(), AI_API_BORG_IDLE_TEXT, "A new controller must be idle.")
	TEST_ASSERT(!controller.stop_task(), "Stopping with no task must report there was nothing to stop.")
	ai_api_detach_cyborg_controller(borg)
	TEST_ASSERT(isnull(borg.ai_controller), "Detaching must clear the cyborg's controller.")
	TEST_ASSERT(QDELETED(controller), "Detaching must delete the controller.")

/// Checks that the cyborg tools reject destinations and items that do not exist, and that a task can be started and stopped.
/datum/unit_test/ai_api_cyborg_tools_reject_unknown

/datum/unit_test/ai_api_cyborg_tools_reject_unknown/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg

	var/datum/ai_api_tool/borg_action/move_to/move_tool = allocate(/datum/ai_api_tool/borg_action/move_to)
	var/datum/ai_api_tool_result/move_result = move_tool.execute(brain, list("destination" = "zzzz no such place"))
	TEST_ASSERT(move_result.is_error, "Moving to an unknown destination must fail.")
	var/datum/ai_api_tool_result/missing_result = move_tool.execute(brain, list())
	TEST_ASSERT(missing_result.is_error, "Moving with no destination must fail.")

	var/datum/ai_api_tool/borg_action/select_tool/select_tool = allocate(/datum/ai_api_tool/borg_action/select_tool)
	var/datum/ai_api_tool_result/select_result = select_tool.execute(brain, list("item" = "zzzz no such item"))
	TEST_ASSERT(select_result.is_error, "Selecting an unknown module item must fail.")

	var/datum/ai_api_tool/borg_action/use_tool_on/use_tool = allocate(/datum/ai_api_tool/borg_action/use_tool_on)
	var/datum/ai_api_tool_result/use_result = use_tool.execute(brain, list("target" = "zzzz"))
	TEST_ASSERT(use_result.is_error, "Using an item with none active must fail.")

	var/datum/ai_api_tool/borg_action/follow/follow_tool = allocate(/datum/ai_api_tool/borg_action/follow)
	var/datum/ai_api_tool_result/follow_result = follow_tool.execute(brain, list("name" = "zzzz"))
	TEST_ASSERT(follow_result.is_error, "Following something unseen must fail.")

	var/datum/ai_api_tool/borg_action/stop/stop_tool = allocate(/datum/ai_api_tool/borg_action/stop)
	var/datum/ai_api_tool_result/stop_result = stop_tool.execute(brain, list())
	TEST_ASSERT(!stop_result.is_error, "Stopping with nothing to stop is not an error.")
	ai_api_detach_cyborg_controller(borg)

/// Checks that a started task is shown by the status text, and that stopping it clears the task and keeps a result.
/datum/unit_test/ai_api_cyborg_task_lifecycle

/datum/unit_test/ai_api_cyborg_task_lifecycle/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_attach_cyborg_controller(borg)
	var/turf/target = get_step(borg, EAST)
	TEST_ASSERT(controller.start_task(AI_API_BORG_TASK_MOVE, target, "Moving to test", "Arrived at test.", AI_API_BORG_MOVE_TIMEOUT), "Starting a move to a real turf must work.")
	TEST_ASSERT_EQUAL(controller.task_kind, AI_API_BORG_TASK_MOVE, "The move must be the current task.")
	TEST_ASSERT(findtext(controller.get_task_text(), "Moving to test"), "The status text must describe the task.")
	TEST_ASSERT(controller.stop_task(), "Stopping a running task must report that it stopped.")
	TEST_ASSERT(isnull(controller.task_kind), "A stopped task must be cleared.")
	TEST_ASSERT(findtext(controller.take_last_result(), "Stopped"), "Stopping must leave a result.")
	TEST_ASSERT(isnull(controller.take_last_result()), "Reading the result must clear it.")
	ai_api_detach_cyborg_controller(borg)
