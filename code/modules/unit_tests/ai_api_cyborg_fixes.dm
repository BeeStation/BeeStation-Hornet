/// Seconds the wait test asks to wait for, far longer than the task it waits on.
#define AI_API_FIXES_LONG_WAIT 60
/// How many seconds into the wait the test finishes the task.
#define AI_API_FIXES_FINISH_AFTER (1 SECONDS)

/// A brain that is always allowed to act, so a tool can run against a cyborg without a request.
/datum/ai_api_brain/cyborg_fix_test_brain

/datum/ai_api_brain/cyborg_fix_test_brain/can_act()
	return TRUE

/// Checks that a clientless cyborg and a clientless AI can examine a person wearing clothes without a runtime.
/datum/unit_test/ai_api_clientless_examine

/datum/unit_test/ai_api_clientless_examine/Run()
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/obj/item/clothing/under/color/grey/uniform = allocate(/obj/item/clothing/under/color/grey)
	TEST_ASSERT(person.equip_to_slot_if_possible(uniform, ITEM_SLOT_ICLOTHING), "The person must wear the uniform.")
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	check_examine(person, borg, uniform)
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	check_examine(person, ai, uniform)

/// Examines the person as the viewer and checks the worn uniform is named, with no link that nobody could click.
/datum/unit_test/ai_api_clientless_examine/proc/check_examine(mob/living/carbon/human/person, mob/viewer, obj/item/uniform)
	TEST_ASSERT_NULL(viewer.client, "The viewer must have no client.")
	var/text = jointext(person.examine(viewer), "\n")
	TEST_ASSERT(findtext(text, uniform.name), "[viewer] must see the worn uniform in the examine text: [text]")
	TEST_ASSERT(!findtext(text, ";examine=1"), "[viewer] has no chat, so the worn item must not be an examine link: [text]") // HUD record links are fine.

/// The wait tool tests: a task of the cyborg that these start must be left alone.
/datum/unit_test/ai_api_cyborg_wait
	/// The cyborg.
	var/mob/living/silicon/robot/borg
	/// The brain that plays it.
	var/datum/ai_api_brain/cyborg_fix_test_brain/brain
	/// The task controller of the cyborg.
	var/datum/ai_controller/ai_api_cyborg/controller

/datum/unit_test/ai_api_cyborg_wait/Run()
	borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	brain = allocate(/datum/ai_api_brain/cyborg_fix_test_brain)
	brain.pawn = borg
	controller = ai_api_attach_cyborg_controller(borg)
	TEST_ASSERT_NOTNULL(controller, "The cyborg must have a task controller.")
	check_wait_keeps_task()
	check_wait_ends_when_task_finishes()
	check_idle_wait_times_out()

/// Starts a long task for the wait tests.
/datum/unit_test/ai_api_cyborg_wait/proc/start_long_task()
	var/turf/here = get_turf(borg)
	TEST_ASSERT(controller.start_task(AI_API_BORG_TASK_FOLLOW, here, "Following test", "Done following.", 0), "The task must start.")

/// A wait that times out must leave the task running.
/datum/unit_test/ai_api_cyborg_wait/proc/check_wait_keeps_task()
	start_long_task()
	var/datum/ai_api_tool/borg_action/wait/wait_tool = allocate(/datum/ai_api_tool/borg_action/wait)
	var/datum/ai_api_tool_result/result = wait_tool.execute(brain, list("seconds" = 1))
	TEST_ASSERT(!result.is_error, "The wait must succeed: [result.text]")
	TEST_ASSERT_EQUAL(controller.task_kind, AI_API_BORG_TASK_FOLLOW, "Waiting must not replace or cancel the running task.")
	TEST_ASSERT(findtext(result.text, "still running"), "The result must say the task still runs: [result.text]")
	controller.stop_task()

/// A wait must end as soon as the task does, long before its own time.
/datum/unit_test/ai_api_cyborg_wait/proc/check_wait_ends_when_task_finishes()
	start_long_task()
	var/datum/ai_api_tool/borg_action/wait/wait_tool = allocate(/datum/ai_api_tool/borg_action/wait)
	var/started = world.time
	addtimer(CALLBACK(src, PROC_REF(finish_task_now)), AI_API_FIXES_FINISH_AFTER)
	var/datum/ai_api_tool_result/result = wait_tool.execute(brain, list("seconds" = AI_API_FIXES_LONG_WAIT))
	TEST_ASSERT(world.time - started < AI_API_FIXES_LONG_WAIT SECONDS / 2, "The wait must end when the task finishes.")
	TEST_ASSERT(findtext(result.text, "Your task ended"), "The result must say the task ended: [result.text]")
	TEST_ASSERT(findtext(result.text, "Done following."), "The result must hold the task's result: [result.text]")
	TEST_ASSERT_NULL(controller.task_kind, "The task must be over.")

/// Finishes the running task, as its behaviour would.
/datum/unit_test/ai_api_cyborg_wait/proc/finish_task_now()
	controller.finish_task(AI_API_BORG_TASK_FOLLOW, controller.task_success_text)

/// With no task, a wait lasts its time.
/datum/unit_test/ai_api_cyborg_wait/proc/check_idle_wait_times_out()
	var/datum/ai_api_tool/borg_action/wait/wait_tool = allocate(/datum/ai_api_tool/borg_action/wait)
	var/datum/ai_api_tool_result/result = wait_tool.execute(brain, list("seconds" = 1))
	TEST_ASSERT(!result.is_error, "The idle wait must succeed: [result.text]")
	TEST_ASSERT(findtext(result.text, "No task is running"), "The result must say no task runs: [result.text]")

#undef AI_API_FIXES_LONG_WAIT
#undef AI_API_FIXES_FINISH_AFTER

/// Checks that instant tools leave a running background task alone and that cyborg_stop cancels it and says where.
/datum/unit_test/ai_api_cyborg_background_task

/datum/unit_test/ai_api_cyborg_background_task/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg_fix_test_brain/brain = allocate(/datum/ai_api_brain/cyborg_fix_test_brain)
	brain.pawn = borg
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_attach_cyborg_controller(borg)
	TEST_ASSERT(controller.start_task(AI_API_BORG_TASK_MOVE, get_step(borg, EAST), "Moving test", "Arrived.", 0), "The move task must start.")
	for(var/tool_type in list(/datum/ai_api_tool/awareness/sight/look/cyborg, /datum/ai_api_tool/borg_action/status, /datum/ai_api_tool/silicon_speech/say_aloud))
		var/datum/ai_api_tool/tool = allocate(tool_type)
		tool.execute(brain, list("message" = "Hello"))
		TEST_ASSERT_EQUAL(controller.task_kind, AI_API_BORG_TASK_MOVE, "[tool_type] must not disturb the running task.")
	var/datum/ai_api_tool/borg_action/stop/stop_tool = allocate(/datum/ai_api_tool/borg_action/stop)
	var/datum/ai_api_tool_result/result = stop_tool.execute(brain, list())
	TEST_ASSERT_NULL(controller.task_kind, "cyborg_stop must cancel the task.")
	TEST_ASSERT(findtext(result.text, "Moving test") && findtext(result.text, "You are at"), "The result must say what was cancelled and where: [result.text]")
