/// Name of the airlock the eye view tests put in a camera-covered place, which no other door has.
#define AI_API_EYE_TEST_DOOR "zzeyedoor"
/// View range the eye view tests give the brain, so any camera tile away from the map corner is out of view.
#define AI_API_EYE_TEST_RANGE 1

/**
 * Tests of ensure_eye_view and of the tools that use it to move the eye by themselves.
 *
 * Builds its own camera coverage: the test map has no cameras. The eye starts on the room's first tile, the camera is on its last.
 */
/datum/unit_test/ai_api_eye_view
	abstract_type = /datum/unit_test/ai_api_eye_view
	/// The AI the tools act as.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain
	/// The tile the eye starts on.
	var/turf/corner
	/// The tile the test camera covers, out of view of the corner.
	var/turf/covered

/datum/unit_test/ai_api_eye_view/Run()
	ai = allocate_ai_api_test_ai()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.attach(ai)
	brain.eye_view_range = AI_API_EYE_TEST_RANGE
	corner = run_loc_floor_bottom_left
	ai.eyeobj.setLoc(corner)
	// The test map has no cameras, so the test makes its own: a working camera on the far tile.
	var/obj/machinery/camera/camera = allocate(/obj/machinery/camera, run_loc_floor_top_right)
	camera.c_tag = "zzeyecamera"
	covered = run_loc_floor_top_right
	// A chunk only refreshes on a timer or when an eye watches it, so refresh the camera's chunk now.
	var/datum/camerachunk/chunk = GLOB.cameranet.getCameraChunk(covered.x, covered.y, covered.z, get_area(covered))
	chunk?.update()
	TEST_ASSERT(get_dist(corner, covered) > AI_API_EYE_TEST_RANGE, "The test room is too small to put the camera out of view of the eye.")
	TEST_ASSERT(ai_api_turf_covered(covered), "The test camera must cover its own tile.")

/datum/unit_test/ai_api_eye_view/Destroy()
	brain?.detach("the test finished")
	return ..()

/// Checks that a target already in the eye's view does not move the eye.
/datum/unit_test/ai_api_eye_view/already_in_view

/datum/unit_test/ai_api_eye_view/already_in_view/Run()
	. = ..()
	ai.eyeobj.setLoc(covered)
	TEST_ASSERT_NULL(brain.ensure_eye_view(covered), "A target on the eye's own covered tile is in view: nothing must be said.")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), covered, "The eye must stay where it was.")

/// Checks that a target out of view moves the eye onto it and says where the eye went.
/datum/unit_test/ai_api_eye_view/moves_to_target

/datum/unit_test/ai_api_eye_view/moves_to_target/Run()
	. = ..()
	var/datum/ai_api_tool_result/outcome = brain.ensure_eye_view(covered)
	TEST_ASSERT(outcome && !outcome.is_error, "A covered target out of view must be reached: [outcome?.text]")
	TEST_ASSERT(findtext(outcome.text, "Eye moved to [get_area_name(covered, TRUE)]"), "The note must name the area: [outcome.text]")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), covered, "The eye must be on the target afterwards.")

/// Checks that a target no camera covers gives an error and leaves the eye alone.
/datum/unit_test/ai_api_eye_view/refuses_uncovered

/datum/unit_test/ai_api_eye_view/refuses_uncovered/Run()
	. = ..()
	ai.eyeobj.setLoc(covered)
	if(ai_api_turf_covered(corner))
		return // The corner is seen by a camera on this map, so this check does not apply.
	var/datum/ai_api_tool_result/outcome = brain.ensure_eye_view(corner)
	TEST_ASSERT(outcome?.is_error && findtext(outcome.text, "No camera covers"), "A tile without coverage must give the no-camera error: [outcome?.text]")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), covered, "A refused move must leave the eye in place.")

/// Checks that a control tool finds an out-of-view machine by name, moves the eye there by itself, and starts its result with the note.
/datum/unit_test/ai_api_eye_view/control_tool_moves_eye

/datum/unit_test/ai_api_eye_view/control_tool_moves_eye/Run()
	. = ..()
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, covered)
	door.name = AI_API_EYE_TEST_DOOR
	var/datum/ai_api_tool/awareness/control/door_control/tool = allocate(/datum/ai_api_tool/awareness/control/door_control)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("door" = AI_API_EYE_TEST_DOOR, "action" = AI_API_DOOR_OPEN))
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), covered, "door_control must move the eye to the door by itself: [result.text]")
	TEST_ASSERT_EQUAL(findtext(result.text, "Eye moved to"), 1, "The result must start with the note: [result.text]")
	TEST_ASSERT(!findtext(result.text, "camera_goto"), "The result must not send the model to camera_goto: [result.text]")

#undef AI_API_EYE_TEST_DOOR
#undef AI_API_EYE_TEST_RANGE
