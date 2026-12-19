/// Tests of the round 6 fixes: area names, camera_goto choice and where an unseen control is.

/// Checks area names match loosely and a trailing "(x,y)" is dropped.
/datum/unit_test/ai_api_fixes_area_names

/datum/unit_test/ai_api_fixes_area_names/Run()
	TEST_ASSERT(ai_api_cyborg_area_match_tier("Arrival Shuttle Hallway", "Arrivals"), "\"Arrivals\" must find \"Arrival Shuttle Hallway\".")
	TEST_ASSERT_EQUAL(ai_api_cyborg_area_match_tier("Supermatter Engine", "Supermatter Engine Chamber"), AI_API_BORG_AREA_MATCH_NAME_IN_QUERY, "A query that says more than the name must still find it.")
	TEST_ASSERT_EQUAL(ai_api_cyborg_area_match_tier("Engineering", "Supermatter Engine Chamber"), 0, "A longer area name that only starts like a query word must not match.")
	TEST_ASSERT_EQUAL(ai_api_strip_coordinate_suffix("Chemistry (103,102)"), "Chemistry", "The coordinates must be cut from a name.")
	TEST_ASSERT_EQUAL(ai_api_strip_coordinate_suffix("Chemistry"), "Chemistry", "A name without coordinates stays.")
	var/list/names = list("Engineering", "Supermatter Engine", "Engineering Foyer", "Arrival Shuttle Hallway")
	TEST_ASSERT_EQUAL(jointext(ai_api_best_area_name_matches(names, "Supermatter Engine Chamber"), "|"), jointext(list("Supermatter Engine"), "|"), "The chamber query must find the engine.")
	TEST_ASSERT_EQUAL(jointext(ai_api_best_area_name_matches(names, "Arrivals"), "|"), jointext(list("Arrival Shuttle Hallway"), "|"), "\"Arrivals\" must find the hallway.")
	TEST_ASSERT_EQUAL(jointext(ai_api_best_area_name_matches(names, "Engineering (164,155)"), "|"), jointext(list("Engineering"), "|"), "Coordinates after a name must not stop the name matching.")
	TEST_ASSERT_EQUAL(length(ai_api_best_area_name_matches(names, "zzzz nothing")), 0, "An unknown name matches nothing.")

/// Checks a name followed by coordinates gives those coordinates, for the cyborg and the AI.
/datum/unit_test/ai_api_fixes_name_with_coordinates

/datum/unit_test/ai_api_fixes_name_with_coordinates/Run()
	TEST_ASSERT_EQUAL(jointext(ai_api_cyborg_parse_coordinates("Chemistry (103,102)"), ","), jointext(list(103, 102), ","), "The cyborg parse must use the coordinates after a name.")
	TEST_ASSERT_EQUAL(jointext(ai_api_cyborg_parse_coordinates("103,102"), ","), jointext(list(103, 102), ","), "Plain coordinates still work.")
	TEST_ASSERT_NULL(ai_api_cyborg_parse_coordinates("Chemistry"), "A name alone is not coordinates.")
	var/turf/spot = get_step(run_loc_floor_bottom_left, EAST)
	TEST_ASSERT_EQUAL(ai_api_parse_coords("Medbay Central ([spot.x],[spot.y])", spot.z), spot, "The AI parse must use the coordinates after a name.")
	TEST_ASSERT_NULL(ai_api_parse_coords("Medbay Central", spot.z), "A name alone is not coordinates.")

/// Checks walking to a name never resolves to a thing under the cyborg when that name is not an area it is in.
/datum/unit_test/ai_api_fixes_destination_not_own_tile

/datum/unit_test/ai_api_fixes_destination_not_own_tile/Run()
	var/mob/living/silicon/robot/cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/obj/item/pen/underfoot = allocate(/obj/item/pen, run_loc_floor_bottom_left)
	underfoot.name = "Zzfixture"
	var/datum/ai_api_tool/borg_action/move_to/tool = allocate(/datum/ai_api_tool/borg_action/move_to)
	var/list/resolved = tool.resolve_destination(cyborg, "Zzfixture")
	TEST_ASSERT(istype(resolved, /datum/ai_api_tool_result), "A name that only matches something under the cyborg must not resolve to its own tile.")
	var/obj/item/pen/beside = allocate(/obj/item/pen, get_step(run_loc_floor_bottom_left, EAST))
	beside.name = "Zzfixture"
	resolved = tool.resolve_destination(cyborg, "Zzfixture")
	TEST_ASSERT(!istype(resolved, /datum/ai_api_tool_result) && resolved[1] == beside, "The same name beside the cyborg must resolve to that thing.")

/// Checks camera_goto goes to the nearest of several matches and names the others.
/datum/unit_test/ai_api_fixes_camera_goto_nearest

/datum/unit_test/ai_api_fixes_camera_goto_nearest/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	ai.eyeobj.setLoc(run_loc_floor_bottom_left)
	var/obj/machinery/camera/near = allocate(/obj/machinery/camera, locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	var/obj/machinery/camera/far = allocate(/obj/machinery/camera, locate(run_loc_floor_bottom_left.x + 9, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	near.c_tag = "Medbay Near"
	far.c_tag = "Medbay Far"
	var/datum/ai_api_tool/awareness/camera_goto/tool = allocate(/datum/ai_api_tool/awareness/camera_goto)
	TEST_ASSERT(tool.get_eye_distance(ai, near) < tool.get_eye_distance(ai, far), "The near camera must measure nearer to the eye.")
	var/datum/ai_api_tool_result/result = tool.move_to_nearest(ai, list("Medbay Far" = far, "Medbay Near" = near))
	TEST_ASSERT(!result.is_error, "Going to the nearest of several cameras must work: [result.text]")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), get_turf(near), "The eye must go to the nearest camera.")
	TEST_ASSERT(findtext(result.text, "Medbay Far"), "The result must name the other match: [result.text]")

/// Checks the error for a control that exists but is out of view says where it is.
/datum/unit_test/ai_api_fixes_control_out_of_view

/datum/unit_test/ai_api_fixes_control_out_of_view/Run()
	var/mob/living/silicon/robot/cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/turf/far_spot = locate(world.maxx - 1, world.maxy - 1, run_loc_floor_bottom_left.z)
	var/obj/machinery/door/airlock/far_door = allocate(/obj/machinery/door/airlock, far_spot)
	far_door.name = "Zzfar airlock"
	var/datum/ai_api_tool/awareness/control/tool = allocate(/datum/ai_api_tool/awareness/control)
	var/text = tool.describe_unseen_matches(cyborg, /obj/machinery/door, "Zzfar")
	TEST_ASSERT(findtext(text, "([far_spot.x],[far_spot.y])") && findtext(text, "cyborg_move_to"), "The note must give the coordinates and say to cyborg_move_to there: [text]")
	TEST_ASSERT_EQUAL(tool.describe_unseen_matches(cyborg, /obj/machinery/door, "Zznothing"), "", "Nothing is said when nothing matches.")
	TEST_ASSERT_EQUAL(tool.describe_unseen_matches(cyborg, /obj/item, "Zzfar"), "", "Only machines are looked for.")
