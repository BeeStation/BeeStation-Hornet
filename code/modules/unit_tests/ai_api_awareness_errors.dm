/// Name that no camera, area, creature or interface has.
#define AI_API_AWARENESS_ERRORS_UNKNOWN "zzz no such thing"

/// Spawns an AI with a brain pointed at it for the awareness error tests.
/datum/unit_test/ai_api_awareness_errors
	abstract_type = /datum/unit_test/ai_api_awareness_errors
	/// The AI the tools act as.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain

/datum/unit_test/ai_api_awareness_errors/Run()
	ai = allocate_ai_api_test_ai()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai

/datum/unit_test/ai_api_awareness_errors/Destroy()
	brain?.pawn = null
	return ..()

/// Runs a tool and asserts that it refuses with an error whose text contains the hint.
/datum/unit_test/ai_api_awareness_errors/proc/assert_error(tool_type, list/input, hint)
	var/datum/ai_api_tool/tool = allocate(tool_type)
	var/datum/ai_api_tool_result/result = tool.execute(brain, input)
	TEST_ASSERT(result.is_error, "[tool_type] must return an error for [json_encode(input)].")
	TEST_ASSERT(findtext(result.text, hint), "[tool_type] error must mention \"[hint]\" but said: [result.text]")

/// Checks that the ring of a turf is always within the ring lists, however far or odd the turf is.
/datum/unit_test/ai_api_awareness_errors/ring_clamp

/datum/unit_test/ai_api_awareness_errors/ring_clamp/Run()
	. = ..()
	var/datum/ai_api_scan/scan = new
	var/turf/corner = locate(1, 1, run_loc_floor_bottom_left.z)
	scan.center = corner
	var/max_range = AI_API_AWARE_LOOK_MAX_RANGE
	var/list/rings = list(scan.ring_index(corner, max_range), scan.ring_index(null, max_range), scan.ring_index(locate(world.maxx, world.maxy, corner.z), max_range))
	for(var/ring in rings)
		TEST_ASSERT(ring >= 1 && ring <= max_range + 1, "Ring [ring] is outside 1 to [max_range + 1].")
	var/list/by_distance = new /list(max_range + 1)
	scan.add_to_ring(by_distance, 0, ai)
	scan.add_to_ring(by_distance, max_range + 50, ai)
	scan.add_to_ring(by_distance, -3, ai)
	scan.add_to_ring(list(), 1, ai)
	TEST_ASSERT_EQUAL(length(by_distance[1]), 2, "Rings below 1 must land in the first ring.")
	TEST_ASSERT_EQUAL(length(by_distance[max_range + 1]), 1, "Rings past the end must land in the last ring.")

/// Checks that look and search_view do not runtime when the eye is in a map corner, where the scan block is clipped.
/datum/unit_test/ai_api_awareness_errors/corner_scan

/datum/unit_test/ai_api_awareness_errors/corner_scan/Run()
	. = ..()
	ai.eyeobj.forceMove(locate(1, 1, run_loc_floor_bottom_left.z))
	var/datum/ai_api_scan/scan = new
	scan.scan(ai)
	scan.collect_all(ai, AI_API_AWARE_SEARCH_MAX_RANGE)
	var/datum/ai_api_tool/awareness/sight/look/tool = allocate(/datum/ai_api_tool/awareness/sight/look)
	TEST_ASSERT(istype(tool.execute(brain, list()), /datum/ai_api_tool_result), "look must return a result from a map corner.")

/// Checks the camera and area tools say what to call next.
/datum/unit_test/ai_api_awareness_errors/camera_errors

/datum/unit_test/ai_api_awareness_errors/camera_errors/Run()
	. = ..()
	assert_error(/datum/ai_api_tool/awareness/camera_goto, list("target" = AI_API_AWARENESS_ERRORS_UNKNOWN), "camera_list")
	assert_error(/datum/ai_api_tool/awareness/camera_goto, list(), "camera_list")
	assert_error(/datum/ai_api_tool/awareness/camera_track, list("name" = AI_API_AWARENESS_ERRORS_UNKNOWN), AI_API_AWARENESS_ERRORS_UNKNOWN)
	assert_error(/datum/ai_api_tool/awareness/camera_track_stop, list(), "camera_track")
	assert_error(/datum/ai_api_tool/awareness/area_info, list("area_name" = AI_API_AWARENESS_ERRORS_UNKNOWN), "exact name")
	assert_error(/datum/ai_api_tool/awareness/area_info, list(), "area_name")

/// Checks the sight tools say how to give a valid name.
/datum/unit_test/ai_api_awareness_errors/sight_errors

/datum/unit_test/ai_api_awareness_errors/sight_errors/Run()
	. = ..()
	assert_error(/datum/ai_api_tool/awareness/sight/examine, list("name" = AI_API_AWARENESS_ERRORS_UNKNOWN), "search_view")
	assert_error(/datum/ai_api_tool/awareness/sight/examine, list(), "look")
	assert_error(/datum/ai_api_tool/awareness/sight/search_view, list(), "query")

/// Checks the interface tools say what to call and what is valid.
/datum/unit_test/ai_api_awareness_errors/interface_errors

/datum/unit_test/ai_api_awareness_errors/interface_errors/Run()
	. = ..()
	assert_error(/datum/ai_api_tool/awareness/interface/open_interface, list("target" = AI_API_AWARENESS_ERRORS_UNKNOWN), "list_interfaces")
	assert_error(/datum/ai_api_tool/awareness/interface/open_interface, list(), "list_interfaces")
	assert_error(/datum/ai_api_tool/awareness/interface/interface_action, list("target" = AI_API_AWARENESS_ERRORS_UNKNOWN, "action" = "x"), "list_interfaces")

#undef AI_API_AWARENESS_ERRORS_UNKNOWN
