/// Spawns an AI with a brain pointed at it for the coordinate tests.
/datum/unit_test/ai_api_coordination
	abstract_type = /datum/unit_test/ai_api_coordination
	/// The AI the tools act as.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain

/datum/unit_test/ai_api_coordination/Run()
	ai = allocate_ai_api_test_ai()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai

/datum/unit_test/ai_api_coordination/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	brain?.pawn = null
	return ..()

/// Checks that look and search_view write the coordinates of what they list, and that the eye header has them.
/datum/unit_test/ai_api_coordination/output_has_coordinates

/datum/unit_test/ai_api_coordination/output_has_coordinates/Run()
	. = ..()
	var/turf/spot = run_loc_floor_bottom_left
	var/turf/neighbour = get_step(spot, EAST)
	var/expected = "([neighbour.x],[neighbour.y])"
	var/datum/ai_api_tool/awareness/sight/look/look_tool = allocate(/datum/ai_api_tool/awareness/sight/look)
	TEST_ASSERT(findtext(look_tool.describe_position(spot, neighbour), expected), "look must give the coordinates of what it lists.")
	var/datum/ai_api_tool/awareness/sight/search_view/search_tool = allocate(/datum/ai_api_tool/awareness/sight/search_view)
	TEST_ASSERT(findtext(search_tool.describe_offset(spot, neighbour), expected), "search_view must give the coordinates of what it lists.")
	TEST_ASSERT(findtext(look_tool.get_eye_area_name(ai), "(") && findtext(look_tool.get_eye_area_name(ai), ","), "The eye's area line must carry its coordinates.")

/// Checks the coordinate parser accepts the usual spellings and rejects names and off-map values.
/datum/unit_test/ai_api_coordination/parse_coords

/datum/unit_test/ai_api_coordination/parse_coords/Run()
	. = ..()
	var/turf/spot = run_loc_floor_bottom_left
	TEST_ASSERT_EQUAL(ai_api_parse_coords("[spot.x],[spot.y]", spot.z), spot, "Plain x,y must parse.")
	TEST_ASSERT_EQUAL(ai_api_parse_coords("( [spot.x] , [spot.y] )", spot.z), spot, "Parentheses and spaces must parse.")
	TEST_ASSERT_NULL(ai_api_parse_coords("Medbay", spot.z), "A name is not coordinates.")
	TEST_ASSERT_NULL(ai_api_parse_coords("0,0", spot.z), "Coordinates off the map must not parse.")
	TEST_ASSERT_NULL(ai_api_parse_coords(list("1", "2"), spot.z), "Non-text must not parse.")

/// Checks that the route check lists a closed or bolted door on a path with its coordinates and state.
/datum/unit_test/ai_api_coordination/route_lists_doors

/datum/unit_test/ai_api_coordination/route_lists_doors/Run()
	. = ..()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/door_turf = get_step(start, EAST)
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, door_turf)
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, start)
	var/list/path = list(door_turf, get_step(door_turf, EAST))
	var/text = jointext(ai_api_route_door_lines(ai, borg, path), "\n")
	TEST_ASSERT(findtext(text, ai_api_coord_text(door)), "The route check must give the door's coordinates.")
	TEST_ASSERT(findtext(text, "closed") || findtext(text, "unpowered"), "The route check must say the door is shut.")
	door.locked = TRUE
	text = jointext(ai_api_route_door_lines(ai, borg, path), "\n")
	TEST_ASSERT(findtext(text, "bolted"), "A bolted door must be listed as bolted.")
	TEST_ASSERT_EQUAL(jointext(ai_api_route_door_lines(ai, borg, list(start)), ""), "No doors on the way.", "A path without doors must say so.")

/// Checks that camera_goto and the eye helper refuse a tile no camera covers and leave the eye where it was.
/datum/unit_test/ai_api_coordination/eye_uncovered

/datum/unit_test/ai_api_coordination/eye_uncovered/Run()
	. = ..()
	var/turf/eye_turf = get_turf(ai.eyeobj)
	var/turf/spot = get_step(run_loc_floor_bottom_left, NORTH)
	if(ai_api_turf_covered(spot))
		return // The test area has camera coverage, so this check does not apply.
	TEST_ASSERT(!ai_api_move_eye_to(ai, spot), "The eye must not move onto a tile without camera coverage.")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), eye_turf, "A refused eye move must leave the eye in place.")
	var/datum/ai_api_tool/awareness/camera_goto/tool = allocate(/datum/ai_api_tool/awareness/camera_goto)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("target" = "[spot.x],[spot.y]"))
	TEST_ASSERT(result.is_error, "camera_goto must refuse coordinates no camera covers.")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), eye_turf, "camera_goto must not move the eye to an uncovered tile.")
	TEST_ASSERT_NULL(ai_api_area_turf("zzz no such area", eye_turf), "An unknown area name must give no tile.")
