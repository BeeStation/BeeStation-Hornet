/// Builds a wall of closets across the test room at the column two tiles right of the bottom left, leaving the tile
/// two above the bottom for a door. Returns the tile of the gap.
/datum/unit_test/proc/build_closet_wall_with_gap()
	var/turf/origin = run_loc_floor_bottom_left
	for(var/offset in 0 to 4)
		if(offset == 2)
			continue
		allocate(/obj/structure/closet, locate(origin.x + 2, origin.y + offset, origin.z))
	return locate(origin.x + 2, origin.y + 2, origin.z)

/// Checks that coordinates are parsed strictly, in each accepted form, and that anything else is not coordinates.
/datum/unit_test/ai_api_navigation_parse_coordinates

/datum/unit_test/ai_api_navigation_parse_coordinates/Run()
	for(var/accepted in list("12,34", "(12, 34)", " 12 , 34 ", "(12,34)", "12, 34"))
		var/list/parsed = ai_api_cyborg_parse_coordinates(accepted)
		TEST_ASSERT(parsed, "\"[accepted]\" must be accepted as coordinates.")
		TEST_ASSERT(parsed[1] == 12 && parsed[2] == 34, "\"[accepted]\" must give 12 and 34.")
	for(var/rejected in list("", "12", "a,b", "-1,5", "1.5,2", "12,34,56", "(12,34", "12 34", "locate(1,2,3)", "123456,1", "0x10,3"))
		TEST_ASSERT(isnull(ai_api_cyborg_parse_coordinates(rejected)), "\"[rejected]\" must not be accepted as coordinates.")
	TEST_ASSERT(isnull(ai_api_cyborg_parse_coordinates(null)), "Nothing must not be coordinates.")
	TEST_ASSERT(isnull(ai_api_cyborg_parse_coordinates(12)), "A number must not be coordinates.")
	var/list/clamped = ai_api_cyborg_clamp_coordinates(list(0, 99999))
	TEST_ASSERT_EQUAL(clamped[1], 1, "X must be limited to the world.")
	TEST_ASSERT_EQUAL(clamped[2], world.maxy, "Y must be limited to the world.")
	TEST_ASSERT(clamped[3], "A moved coordinate must be flagged.")
	TEST_ASSERT(!ai_api_cyborg_clamp_coordinates(list(1, 1))[3], "A coordinate inside the world must not be flagged.")

/// Checks that area names match exact, then prefix, then substring, then by words, ignoring case, and that misses get suggestions.
/datum/unit_test/ai_api_navigation_area_matching

/datum/unit_test/ai_api_navigation_area_matching/Run()
	var/list/entries = list()
	var/distance = 0
	for(var/area_name in list("Medbay Central", "Medbay Storage", "Engineering Foyer", "Bridge"))
		var/datum/ai_api_cyborg_area_entry/entry = new
		entry.name = area_name
		entry.center_x = 10 + distance
		entry.center_y = 20
		entry.distance = ++distance
		entries += entry

	TEST_ASSERT_EQUAL(length(ai_api_cyborg_match_areas(entries, "BRIDGE")), 1, "An exact name must match whatever its case.")
	var/list/prefix_matches = ai_api_cyborg_match_areas(entries, "medbay")
	TEST_ASSERT_EQUAL(length(prefix_matches), 2, "A prefix must match every area that starts with it.")
	var/datum/ai_api_cyborg_area_entry/first_match = prefix_matches[1]
	TEST_ASSERT_EQUAL(first_match.name, "Medbay Central", "The name closest to the prefix must come first.")
	TEST_ASSERT_EQUAL(ai_api_cyborg_area_match_tier("Engineering Foyer", "foyer"), AI_API_BORG_AREA_MATCH_SUBSTRING, "A substring must match as a substring.")
	TEST_ASSERT_EQUAL(ai_api_cyborg_area_match_tier("Engineering Foyer", "foyer engineering"), AI_API_BORG_AREA_MATCH_WORDS, "Words in another order must match by words.")
	TEST_ASSERT_EQUAL(ai_api_cyborg_area_match_tier("Medbay Central", "medbay central"), AI_API_BORG_AREA_MATCH_EXACT, "The exact name must be the best match.")
	TEST_ASSERT_EQUAL(ai_api_cyborg_area_match_tier("Medbay Central", "zzzz no such place"), 0, "Unrelated words must not match.")
	TEST_ASSERT_EQUAL(length(ai_api_cyborg_match_areas(entries, "zzzz no such place")), 0, "Nothing must match an unknown name.")
	var/list/suggestions = ai_api_cyborg_closest_areas(entries, "Medbay Lobby", 3)
	TEST_ASSERT_EQUAL(length(suggestions), 3, "Suggestions must be capped at the limit.")
	var/datum/ai_api_cyborg_area_entry/first_suggestion = suggestions[1]
	TEST_ASSERT(findtext(first_suggestion.name, "Medbay"), "Suggestions must start with areas sharing a word.")
	TEST_ASSERT(findtext(ai_api_cyborg_describe_area_entries(suggestions), "(10,20)"), "Suggestions must carry coordinates.")

/// Checks that a route through a closed firelock is planned, and that the walk opens the firelock when the cyborg stands before it.
/datum/unit_test/ai_api_navigation_route_through_firelock

/datum/unit_test/ai_api_navigation_route_through_firelock/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)
	var/turf/gap = build_closet_wall_with_gap()
	var/obj/machinery/door/firedoor/door = allocate(/obj/machinery/door/firedoor/closed, gap)
	door.machine_stat &= ~NOPOWER
	TEST_ASSERT(door.density, "The firelock must start closed.")
	var/turf/goal = locate(origin.x + 4, origin.y, origin.z)

	var/datum/ai_api_cyborg_route/plan = ai_api_test_plan_route(borg, goal)
	TEST_ASSERT(!plan.refusal, "A way through a closed firelock must be planned: [plan.refusal]")
	TEST_ASSERT_EQUAL(length(plan.legs), 1, "The firelock must be a leg of the walk.")
	var/list/leg = plan.legs[1]
	TEST_ASSERT_EQUAL(leg[2], door, "The leg must name the firelock.")
	TEST_ASSERT_EQUAL(leg[3], gap, "The leg must end on the tile of the firelock.")

	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_attach_cyborg_controller(borg)
	controller.set_route_legs(plan.legs)
	TEST_ASSERT_EQUAL(controller.get_leg_hop(), leg[1], "Away from the door the walk must go to the tile before it.")
	borg.forceMove(leg[1])
	controller.get_leg_hop() // Clicks the firelock.
	for(var/tick in 1 to 100)
		if(!door.density && !door.operating) // The door must finish opening, or the test deletes it mid-animation.
			break
		sleep(1)
	TEST_ASSERT(!door.density, "The walk must open the firelock the way a cyborg click does.")
	TEST_ASSERT_EQUAL(controller.get_leg_hop(), gap, "With the door open the walk must go onto its tile.")
	borg.forceMove(gap)
	TEST_ASSERT(isnull(controller.get_leg_hop()), "Once on the tile of the door the leg must be done.")
	TEST_ASSERT(!controller.has_route_legs(), "No legs must be left.")
	ai_api_detach_cyborg_controller(borg)

/// Checks that a bolted airlock is walked through (the walk unbolts it), and that one whose bolts cannot be raised is named in the refusal.
/datum/unit_test/ai_api_navigation_bolted_door

/datum/unit_test/ai_api_navigation_bolted_door/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)
	var/turf/gap = build_closet_wall_with_gap()
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, gap)
	door.machine_stat &= ~NOPOWER
	door.locked = TRUE
	var/turf/goal = locate(origin.x + 4, origin.y, origin.z)

	var/datum/ai_api_cyborg_route/plan = ai_api_test_plan_route(borg, goal)
	TEST_ASSERT(!plan.refusal, "A bolted airlock whose bolts can be raised must not block: [plan.refusal]")
	TEST_ASSERT_EQUAL(length(plan.legs), 1, "The bolted airlock must be a leg of the walk.")
	borg.forceMove(get_step(gap, WEST))
	ai_api_cyborg_help_door(borg, door)
	TEST_ASSERT(!door.locked, "The walk must raise the bolts with the cyborg's own bolt click.")

	door.locked = TRUE
	door.wires.cut(WIRE_BOLTS)
	borg.forceMove(origin)
	var/datum/ai_api_cyborg_route/refused = ai_api_test_plan_route(borg, goal)
	TEST_ASSERT(refused.partial_to, "A bolted airlock with a cut bolt wire must stop the route short, not refuse a cyborg that can still get closer: [refused.refusal]")
	TEST_ASSERT(findtext(refused.blocker, "bolted"), "The blocker must say the door is bolted: [refused.blocker]")
	TEST_ASSERT(findtext(refused.blocker, "([gap.x],[gap.y])"), "The blocker must name the door's coordinates: [refused.blocker]")
	TEST_ASSERT(findtext(refused.blocker, "binary"), "The blocker must say how to get past it: [refused.blocker]")

/// Checks that coordinates work as destinations, bad coordinates are refused with a hint, and the area list works.
/datum/unit_test/ai_api_navigation_tools

/datum/unit_test/ai_api_navigation_tools/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/move_to/move_tool = allocate(/datum/ai_api_tool/borg_action/move_to)

	var/datum/ai_api_tool_result/moving = move_tool.execute(brain, list("destination" = "[origin.x + 1],[origin.y + 3]"))
	TEST_ASSERT(!moving.is_error, "Coordinates on open floor must start a move: [moving.text]")
	TEST_ASSERT(findtext(moving.text, "([origin.x + 1],[origin.y + 3])"), "The result must repeat the coordinates: [moving.text]")
	TEST_ASSERT(findtext(moving.text, "Route search queued"), "The result must say the route search is queued: [moving.text]")
	ai_api_test_finish_queued_plans()
	var/datum/ai_controller/ai_api_cyborg/walker = ai_api_get_cyborg_controller(borg)
	TEST_ASSERT_EQUAL(walker?.task_kind, AI_API_BORG_TASK_MOVE, "When the route is planned the walk must start.")
	var/datum/ai_api_tool_result/unknown = move_tool.execute(brain, list("destination" = "zzzz,1"))
	TEST_ASSERT(unknown.is_error, "Text that is not coordinates or a name must be refused.")
	TEST_ASSERT(findtext(unknown.text, "No such name"), "The refusal must say which case it is: [unknown.text]")
	var/datum/ai_api_tool_result/wall = move_tool.execute(brain, list("destination" = "[origin.x - 1],[origin.y]"))
	TEST_ASSERT(!wall.is_error || findtext(wall.text, "unsafe or solid"), "A wall tile must resolve to a nearby floor or be refused with a reason.")

	var/datum/ai_api_tool/borg_action/list_areas/list_tool = allocate(/datum/ai_api_tool/borg_action/list_areas)
	var/datum/ai_api_tool_result/listed = list_tool.execute(brain, list())
	TEST_ASSERT(!listed.is_error, "Listing areas must work: [listed.text]")
	TEST_ASSERT(findtext(listed.text, "tiles"), "The list must give distances: [listed.text]")
	TEST_ASSERT(list_tool.execute(brain, list("page" = 0)).is_error, "Page 0 must be refused.")
	TEST_ASSERT(list_tool.execute(brain, list("filter" = 5)).is_error, "A filter that is not text must be refused.")
	ai_api_detach_cyborg_controller(borg)
