/// Name that no airlock has.
#define AI_API_CONTROLS_TEST_UNKNOWN "zzz no such thing"

/// Spawns an AI with a brain pointed at it for the control tool tests.
/datum/unit_test/ai_api_controls_base
	abstract_type = /datum/unit_test/ai_api_controls_base
	/// The AI the tools act as.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain

/datum/unit_test/ai_api_controls_base/Run()
	ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left)
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai

/datum/unit_test/ai_api_controls_base/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	brain?.pawn = null
	return ..()

/// Checks that door_control rejects an unknown or invisible door and an unknown action.
/datum/unit_test/ai_api_controls_base/door_rejects

/datum/unit_test/ai_api_controls_base/door_rejects/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/door_control/tool = allocate(/datum/ai_api_tool/awareness/control/door_control)
	var/obj/machinery/door/airlock/far_door = allocate(/obj/machinery/door/airlock, run_loc_floor_top_right)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("door" = AI_API_CONTROLS_TEST_UNKNOWN, "action" = AI_API_DOOR_OPEN))
	TEST_ASSERT(result.is_error, "door_control must reject a door that does not exist.")
	result = tool.execute(brain, list("door" = far_door.name, "action" = AI_API_DOOR_OPEN))
	TEST_ASSERT(result.is_error, "door_control must reject a door the eye cannot see.")
	TEST_ASSERT(far_door.density, "A rejected door_control must not open the door.")
	result = tool.execute(brain, list("door" = far_door.name, "action" = AI_API_CONTROLS_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error, "door_control must reject an unknown action.")
	result = tool.execute(brain, list("door" = far_door.name))
	TEST_ASSERT(result.is_error, "door_control must reject a missing action.")

/// Checks that call_shuttle rejects a reason that is too short or missing.
/datum/unit_test/ai_api_controls_base/shuttle_short_reason

/datum/unit_test/ai_api_controls_base/shuttle_short_reason/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/call_shuttle/tool = allocate(/datum/ai_api_tool/awareness/control/call_shuttle)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("reason" = "x"))
	TEST_ASSERT(result.is_error, "call_shuttle must reject a reason shorter than the minimum.")
	result = tool.execute(brain, list())
	TEST_ASSERT(result.is_error, "call_shuttle must reject a missing reason.")

/// Checks that set_hologram_appearance rejects a choice that is not in its list.
/datum/unit_test/ai_api_controls_base/hologram_rejects

/datum/unit_test/ai_api_controls_base/hologram_rejects/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/set_hologram_appearance/tool = allocate(/datum/ai_api_tool/awareness/control/set_hologram_appearance)
	var/icon/before = ai.holo_icon
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("choice" = AI_API_CONTROLS_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error, "set_hologram_appearance must reject a choice that is not offered.")
	TEST_ASSERT_EQUAL(ai.holo_icon, before, "A rejected choice must not change the hologram.")

#undef AI_API_CONTROLS_TEST_UNKNOWN
