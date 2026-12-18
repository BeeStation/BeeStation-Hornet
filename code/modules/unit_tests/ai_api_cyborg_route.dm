/// Checks that the route tool describes areas and doors, reports a bolted door as blocking, and rejects unknown destinations with a hint.
/datum/unit_test/ai_api_cyborg_route_tool

/datum/unit_test/ai_api_cyborg_route_tool/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/route/route_tool = allocate(/datum/ai_api_tool/borg_action/route)

	var/datum/ai_api_tool_result/unknown_result = route_tool.execute(brain, list("destination" = "zzzz no such place"))
	TEST_ASSERT(unknown_result.is_error, "A route to an unknown destination must be an error.")
	TEST_ASSERT(findtext(unknown_result.text, "Area names look like"), "The error must say what a destination looks like.")
	var/datum/ai_api_tool_result/missing_result = route_tool.execute(brain, list())
	TEST_ASSERT(missing_result.is_error, "A route with no destination must be an error.")

	var/turf/door_turf = get_step(borg, EAST)
	var/turf/far_turf = get_step(door_turf, EAST)
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, door_turf)
	var/list/path = list(door_turf, far_turf)

	var/datum/ai_api_tool_result/open_result = route_tool.describe_route(borg, "the test spot", 2, path)
	TEST_ASSERT(!open_result.is_error, "A route through a door the cyborg can open must succeed: [open_result.text]")
	TEST_ASSERT(findtext(open_result.text, "Areas:"), "The route must list the areas.")
	TEST_ASSERT(findtext(open_result.text, "Doors:"), "The route must list the door on it.")

	door.welded = TRUE
	var/datum/ai_api_tool_result/bolted_result = route_tool.describe_route(borg, "the test spot", 2, path)
	TEST_ASSERT(bolted_result.is_error, "A route through a welded door must be an error.")
	TEST_ASSERT(findtext(bolted_result.text, "welded"), "The error must say the door is welded.")
	TEST_ASSERT(findtext(bolted_result.text, "AI Private"), "The error must say what to do about it.")

/// Checks the hop maths of staged moves: the hop point lies along the line, within the distance, and short trips are not split.
/datum/unit_test/ai_api_cyborg_staged_hops

/datum/unit_test/ai_api_cyborg_staged_hops/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/turf/near = locate(min(origin.x + 3, world.maxx), origin.y, origin.z)
	TEST_ASSERT_EQUAL(ai_api_cyborg_hop_point(origin, near, AI_API_BORG_HOP_DISTANCE), near, "A destination within one hop must be the hop itself.")

	var/turf/far = locate(world.maxx, origin.y, origin.z)
	var/total = get_dist(origin, far)
	if(total > AI_API_BORG_HOP_DISTANCE * 2)
		var/turf/hop = ai_api_cyborg_hop_point(origin, far, AI_API_BORG_HOP_DISTANCE)
		TEST_ASSERT_EQUAL(get_dist(origin, hop), AI_API_BORG_HOP_DISTANCE, "A far destination must give a hop one hop length away.")
		TEST_ASSERT(get_dist(hop, far) < total, "The hop must be closer to the destination.")
		TEST_ASSERT_EQUAL(hop.y, origin.y, "A hop along a straight corridor must stay on the corridor.")

	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)
	var/turf/picked = ai_api_cyborg_pick_hop(borg, far, null)
	if(picked)
		TEST_ASSERT(get_dist(picked, far) < get_dist(origin, far), "A picked hop must make progress.")
		var/turf/second = ai_api_cyborg_pick_hop(borg, far, list(picked))
		TEST_ASSERT(second != picked, "A rejected hop must not be picked again.")

/// Checks that the time a move may take grows with its distance and never drops below the base timeout.
/datum/unit_test/ai_api_cyborg_move_timeout_scales

/datum/unit_test/ai_api_cyborg_move_timeout_scales/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(ai_api_cyborg_move_timeout(borg, 5), AI_API_BORG_MOVE_TIMEOUT, "A short move gets the base timeout.")
	TEST_ASSERT(ai_api_cyborg_move_timeout(borg, 100000) > AI_API_BORG_MOVE_TIMEOUT, "A very long move gets a longer timeout.")
