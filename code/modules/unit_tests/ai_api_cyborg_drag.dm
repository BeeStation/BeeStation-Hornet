/// Checks that a drag pulls a person, hands over to the move task, keeps the pull while the cyborg walks, and reports it.
/datum/unit_test/ai_api_cyborg_drag_keeps_pull

/datum/unit_test/ai_api_cyborg_drag_keeps_pull/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, get_step(borg, EAST))
	patient.real_name = "Drag Patient"
	patient.name = "Drag Patient"
	var/obj/item/marker = allocate(/obj/item, locate(borg.x + 1, borg.y + 3, borg.z))
	marker.name = "drag marker"

	var/datum/ai_api_tool/borg_action/drag_to/drag_tool = allocate(/datum/ai_api_tool/borg_action/drag_to)
	var/datum/ai_api_tool_result/result = drag_tool.execute(brain, list("target" = "Drag Patient", "destination" = "drag marker"))
	TEST_ASSERT(!result.is_error, "Dragging a visible person to a visible marker must start: [result.text]")
	ai_api_test_finish_queued_plans()
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(borg)
	TEST_ASSERT_EQUAL(controller.task_kind, AI_API_BORG_TASK_PULL, "A drag must begin with the pull task.")

	borg.start_pulling(patient) // What the pull behaviour does on arrival.
	TEST_ASSERT(controller.continue_drag(), "A finished pull of a drag must hand over to the move task.")
	TEST_ASSERT_EQUAL(controller.task_kind, AI_API_BORG_TASK_MOVE, "The drag must go on as a move task.")
	TEST_ASSERT_EQUAL(borg.pulling, patient, "Handing over must keep the pull.")
	for(var/step_count in 1 to 2)
		borg.Move(get_step(borg, NORTH))
	TEST_ASSERT_EQUAL(borg.pulling, patient, "Walking must not drop the pull on an open floor.")
	TEST_ASSERT(get_dist(borg, patient) <= 1, "The person must be dragged along.")
	controller.on_behavior_finished(AI_API_BORG_TASK_MOVE, TRUE)
	TEST_ASSERT(findtext(controller.take_last_result(), "still pulling"), "The result of the move must say the cyborg still pulls the person.")
	ai_api_detach_cyborg_controller(borg)

/// Checks that carrying puts a person on the cyborg's back through the game's buckle code, and that spinning throws them off.
/datum/unit_test/ai_api_cyborg_carry_and_spin

/datum/unit_test/ai_api_cyborg_carry_and_spin/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, get_turf(borg))
	patient.name = "Carry Patient"

	var/datum/ai_api_tool/borg_action/carry/carry_tool = allocate(/datum/ai_api_tool/borg_action/carry)
	TEST_ASSERT(isnull(carry_tool.get_carry_problem(borg, patient, patient.name)), "A person next to a cyborg that allows riders must be carriable.")
	TEST_ASSERT(carry_tool.run_carry(borg, patient, patient.name), "Carrying must buckle the person to the cyborg.")
	TEST_ASSERT(patient in borg.buckled_mobs, "The carried person must be among the cyborg's riders.")
	TEST_ASSERT(carry_tool.get_carry_problem(borg, patient, patient.name), "Carrying someone who already rides must be refused.")

	var/datum/ai_api_tool/borg_action/spin/spin_tool = allocate(/datum/ai_api_tool/borg_action/spin)
	var/datum/ai_api_tool_result/spin_result = spin_tool.execute(brain, list())
	TEST_ASSERT(!spin_result.is_error, "Spinning must work: [spin_result.text]")
	TEST_ASSERT(!(patient in borg.buckled_mobs), "Spinning must throw the rider off.")
	TEST_ASSERT(findtext(spin_result.text, "laws"), "The spin result must remind the cyborg of its laws.")

	var/datum/ai_api_tool/borg_action/drop_rider/drop_tool = allocate(/datum/ai_api_tool/borg_action/drop_rider)
	TEST_ASSERT(!drop_tool.execute(brain, list()).is_error, "Dropping riders when there are none is not an error.")
	ai_api_detach_cyborg_controller(borg)

/// Checks that the drag, carry and spin tools reject unknown targets and destinations with a hint.
/datum/unit_test/ai_api_cyborg_drag_rejects_unknown

/datum/unit_test/ai_api_cyborg_drag_rejects_unknown/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, get_step(borg, EAST))
	patient.name = "Known Patient"

	var/datum/ai_api_tool/borg_action/drag_to/drag_tool = allocate(/datum/ai_api_tool/borg_action/drag_to)
	var/datum/ai_api_tool_result/unknown_target = drag_tool.execute(brain, list("target" = "zzzz", "destination" = "Medbay Central"))
	TEST_ASSERT(unknown_target.is_error, "Dragging an unknown target must fail.")
	TEST_ASSERT(findtext(unknown_target.text, "cyborg_look"), "The error must point at cyborg_look.")
	var/datum/ai_api_tool_result/unknown_destination = drag_tool.execute(brain, list("target" = "Known Patient", "destination" = "zzzz no such place"))
	TEST_ASSERT(unknown_destination.is_error, "Dragging to an unknown destination must fail.")
	TEST_ASSERT(findtext(unknown_destination.text, "area name"), "The error must say what a destination looks like.")
	TEST_ASSERT(drag_tool.execute(brain, list("target" = "Known Patient")).is_error, "Dragging without a destination must fail.")

	var/datum/ai_api_tool/borg_action/carry/carry_tool = allocate(/datum/ai_api_tool/borg_action/carry)
	var/datum/ai_api_tool_result/unknown_carry = carry_tool.execute(brain, list("target" = "zzzz"))
	TEST_ASSERT(unknown_carry.is_error, "Carrying an unknown target must fail.")
	TEST_ASSERT(findtext(unknown_carry.text, "cyborg_look"), "The error must point at cyborg_look.")
	ai_api_detach_cyborg_controller(borg)
