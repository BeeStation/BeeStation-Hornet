/// A cyborg with a brain and reflexes bound, and a human who can hit it.
/datum/unit_test/ai_api_reflex_cyborg
	abstract_type = /datum/unit_test/ai_api_reflex_cyborg
	/// The cyborg the reflexes protect.
	var/mob/living/silicon/robot/robot
	/// The brain that plays it.
	var/datum/ai_api_brain/cyborg/brain
	/// The attacker.
	var/mob/living/carbon/human/attacker

/datum/unit_test/ai_api_reflex_cyborg/Run()
	robot = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	attacker = allocate(/mob/living/carbon/human/consistent, get_step(run_loc_floor_bottom_left, EAST))
	brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = robot
	brain.build_tools()
	ai_api_attach_cyborg_controller(robot)
	brain.get_reflexes().bind(robot)

/datum/unit_test/ai_api_reflex_cyborg/Destroy()
	brain?.pawn = null
	return ..()

/// Makes the attacker hit the cyborg once for a little brute damage.
/datum/unit_test/ai_api_reflex_cyborg/proc/hit()
	SEND_SIGNAL(robot, COMSIG_ATOM_ATTACK_HAND, attacker)
	robot.adjustBruteLoss(5)
	sleep(1 SECONDS) // The response may sleep while it paths.

/// Returns how many reflex events the brain has queued.
/datum/unit_test/ai_api_reflex_cyborg/proc/count_reflex_events()
	var/count = 0
	for(var/datum/ai_api_event/event as anything in brain.events)
		if(event.kind == AI_API_EVENT_REFLEX)
			count++
	return count

/// A hit queues one urgent event and starts the flee, and a second hit during the cooldown queues nothing.
/datum/unit_test/ai_api_reflex_cyborg/attacked_once

/datum/unit_test/ai_api_reflex_cyborg/attacked_once/Run()
	. = ..()
	hit()
	TEST_ASSERT_EQUAL(count_reflex_events(), 1, "A hit by a mob must queue one reflex event.")
	var/datum/ai_api_event/event
	for(var/datum/ai_api_event/candidate as anything in brain.events)
		if(candidate.kind == AI_API_EVENT_REFLEX)
			event = candidate
	TEST_ASSERT(event.is_urgent(), "A reflex event must be urgent so the model hears it at once.")
	if(findtext(event.text, "fleeing toward"))
		var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(robot)
		TEST_ASSERT_EQUAL(controller.task_kind, AI_API_BORG_TASK_FLEE, "The event says the cyborg flees, so a flee task must run.")
	hit()
	TEST_ASSERT_EQUAL(count_reflex_events(), 1, "The cooldown must stop a burst of hits from firing again.")
	brain.get_reflexes().find("on_attacked").next_fire = 0
	hit()
	TEST_ASSERT_EQUAL(count_reflex_events(), 2, "After the cooldown the reflex must fire again.")

/// A reflex that is off does nothing, and the state line names it.
/datum/unit_test/ai_api_reflex_cyborg/disabled

/datum/unit_test/ai_api_reflex_cyborg/disabled/Run()
	. = ..()
	TEST_ASSERT_EQUAL(brain.get_reflex_section(), "", "With every reflex at its start the state line must be empty.")
	var/datum/ai_api_tool/reflexes/tool = allocate(/datum/ai_api_tool/reflexes)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("action" = "set", "name" = "on_attacked", "on" = FALSE))
	TEST_ASSERT(!result.is_error, "Turning a reflex off must work: [result.text]")
	TEST_ASSERT_EQUAL(brain.get_reflex_section(), "Reflexes: on_attacked off", "The state line must list the changed reflex.")
	hit()
	TEST_ASSERT_EQUAL(count_reflex_events(), 0, "A reflex that is off must not queue an event.")
	TEST_ASSERT(!ai_api_get_cyborg_controller(robot).task_kind, "A reflex that is off must not start a task.")

/// The tool refuses a response the reflex does not have, and a shunt reflex on a cyborg.
/datum/unit_test/ai_api_reflex_cyborg/tool_errors

/datum/unit_test/ai_api_reflex_cyborg/tool_errors/Run()
	. = ..()
	var/datum/ai_api_tool/reflexes/tool = allocate(/datum/ai_api_tool/reflexes)
	TEST_ASSERT(tool.execute(brain, list("action" = "set", "name" = "on_attacked", "response" = "bolt")).is_error, "A response the reflex lacks must be refused.")
	TEST_ASSERT(tool.execute(brain, list("action" = "set", "name" = "core_low_shunt", "on" = TRUE)).is_error, "A cyborg has no core_low_shunt.")
	TEST_ASSERT(!tool.execute(brain, list("action" = "list")).is_error, "Listing must work.")
	TEST_ASSERT(findtext(brain.get_reflex_reminder(), "reflexes"), "The reminder must name the tool.")

/// A law change event asks the AI to check its reflexes, and a malf AI's low-health shunt reflex fires.
/datum/unit_test/ai_api_reflex_ai

/datum/unit_test/ai_api_reflex_ai/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	brain.build_tools()
	var/datum/ai_api_tool/reflexes/tool = allocate(/datum/ai_api_tool/reflexes)
	brain.get_reflexes().bind(ai)
	brain.report_law_change()
	var/datum/ai_api_event/law_event = brain.events[length(brain.events)]
	TEST_ASSERT(findtext(law_event.text, "reflexes"), "The law change event must ask for a reflex check.")
	TEST_ASSERT(tool.execute(brain, list("action" = "set", "name" = "core_low_shunt", "on" = TRUE)).is_error, "A lawful AI must not be able to set core_low_shunt.")
	ai_api_test_make_malf(ai)
	var/obj/machinery/power/apc/apc = allocate(/obj/machinery/power/apc, run_loc_floor_bottom_left, SOUTH, TRUE)
	apc.malfai = ai
	if(!length(ai_api_get_hacked_apcs(ai))) // The test level may not count as the station, and then the set call must refuse.
		TEST_ASSERT(tool.execute(brain, list("action" = "set", "name" = "core_low_shunt", "on" = TRUE)).is_error, "With no hacked APC the shunt reflex must be refused.")
	var/datum/ai_api_reflex/shunt_reflex = brain.get_reflexes().find("core_low_shunt")
	shunt_reflex.enabled = TRUE
	shunt_reflex.threshold = 40
	brain.events.Cut()
	ai.adjustBruteLoss(ai.maxHealth * 0.8)
	sleep(1 SECONDS)
	var/found = FALSE
	for(var/datum/ai_api_event/event as anything in brain.events)
		if(event.kind == AI_API_EVENT_REFLEX && findtext(event.text, "core at"))
			found = TRUE
	TEST_ASSERT(found, "Damage that takes the core under the threshold must fire core_low_shunt and queue its event.")
	apc.malfai = null // Its Destroy reads the AI's module picker, which the test AI lacks.
	brain.pawn = null
