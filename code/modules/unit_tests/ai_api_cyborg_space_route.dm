/// Turns the middle 3x3 of the 5x5 test room into space, with nothing beside any of it to push off from. Returns the middle tile.
/datum/unit_test/proc/build_space_block()
	var/turf/origin = run_loc_floor_bottom_left
	for(var/offset_x in 1 to 3)
		for(var/offset_y in 1 to 3)
			var/turf/to_change = locate(origin.x + offset_x, origin.y + offset_y, origin.z)
			to_change.ChangeTurf(/turf/open/space)
	return locate(origin.x + 2, origin.y + 2, origin.z)

/// Puts the middle 3x3 of the test room back to floor.
/datum/unit_test/proc/clear_space_block()
	var/turf/origin = run_loc_floor_bottom_left
	for(var/offset_x in 1 to 3)
		for(var/offset_y in 1 to 3)
			var/turf/to_change = locate(origin.x + offset_x, origin.y + offset_y, origin.z)
			to_change.ChangeTurf(/turf/open/floor/iron)

/// Checks that space with a lattice in it gives a full route through the lattice for a cyborg with no thrusters.
/datum/unit_test/ai_api_cyborg_space_route_lattice

/datum/unit_test/ai_api_cyborg_space_route_lattice/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/turf/middle = build_space_block()
	var/turf/lattice_turf = locate(origin.x + 1, origin.y + 2, origin.z)
	allocate(/obj/structure/lattice, lattice_turf)
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)
	TEST_ASSERT(!borg.ionpulse, "The test cyborg must have no thrusters.")
	TEST_ASSERT(ai_api_cyborg_space_support(lattice_turf), "A lattice tile must have something to push off from.")
	TEST_ASSERT(ai_api_cyborg_space_support(middle), "A tile beside a lattice must have something to push off from.")
	TEST_ASSERT(!ai_api_cyborg_space_support(locate(origin.x + 3, origin.y + 2, origin.z)), "A tile two from the lattice must have nothing to push off from.")

	var/datum/ai_api_cyborg_route/plan = ai_api_test_plan_route(borg, middle)
	TEST_ASSERT(!plan.refusal, "A route through space with a lattice must be planned: [plan.refusal]")
	TEST_ASSERT(isnull(plan.partial_to), "The route must reach the goal, not stop short.")
	TEST_ASSERT(lattice_turf in plan.path, "The route must go through the lattice.")
	TEST_ASSERT(plan.space_steps >= 2, "The route must count its space tiles.")
	TEST_ASSERT(!plan.needs_thrusters(), "A route that pushes off the lattice needs no thrusters.")
	clear_space_block()

/// Checks that pure space gives a partial route to the edge of it, and says that space is the blocker, for a cyborg with no thrusters; and a full route with thrusters.
/datum/unit_test/ai_api_cyborg_space_route_pure_space

/datum/unit_test/ai_api_cyborg_space_route_pure_space/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/turf/middle = build_space_block()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)

	var/datum/ai_api_cyborg_route/plan = ai_api_test_plan_route(borg, middle)
	TEST_ASSERT(!plan.refusal, "A cyborg that can get closer must be given a partial plan, not a refusal: [plan.refusal]")
	TEST_ASSERT(plan.partial_to, "With no way to push off, the route must stop short of the space.")
	TEST_ASSERT(!isspaceturf(plan.partial_to), "The route must end on the floor at the edge of the space.")
	TEST_ASSERT_EQUAL(plan.short_by, 2, "The closest floor is two tiles from the middle of the block.")
	TEST_ASSERT(findtext(plan.blocker, "open space"), "The blocker must name the space: [plan.blocker]")
	TEST_ASSERT(findtext(plan.blocker, "thrusters"), "The blocker must say how to get past it: [plan.blocker]")
	TEST_ASSERT(findtext(plan.describe_partial(), "No full route; moving to ([plan.partial_to.x],[plan.partial_to.y]), the closest reachable tile, 2 tiles short."), "The partial plan must be worded as told: [plan.describe_partial()]")

	borg.ionpulse = TRUE
	var/datum/ai_api_cyborg_route/with_thrusters = ai_api_test_plan_route(borg, middle)
	TEST_ASSERT(!with_thrusters.refusal && isnull(with_thrusters.partial_to), "With thrusters the route into space must be a full one: [with_thrusters.refusal]")
	TEST_ASSERT(with_thrusters.needs_thrusters(), "Bare space must need the thrusters on.")
	TEST_ASSERT(ai_api_cyborg_prepare_thrusters(borg), "The thrusters must be switched on for the walk without a client.")
	TEST_ASSERT(borg.ionpulse_on, "The thrusters must be on.")
	clear_space_block()

/// Checks that the closest reachable tile is the one nearest to the goal by straight distance, and that the blocker names the welded door.
/datum/unit_test/ai_api_cyborg_closest_reachable

/datum/unit_test/ai_api_cyborg_closest_reachable/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)
	var/turf/gap = build_closet_wall_with_gap()
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, gap)
	door.machine_stat &= ~NOPOWER
	door.welded = TRUE
	var/turf/goal = locate(origin.x + 4, origin.y + 4, origin.z)

	var/datum/ai_api_cyborg_route/plan = ai_api_test_plan_route(borg, goal)
	TEST_ASSERT(!plan.refusal, "The cyborg can get closer, so it must not be refused: [plan.refusal]")
	TEST_ASSERT_EQUAL(plan.partial_to, locate(origin.x + 1, origin.y + 4, origin.z), "The closest reachable tile is the one in line with the goal, beside the wall.")
	TEST_ASSERT_EQUAL(plan.short_by, 3, "The plan must say how far short it ends.")
	TEST_ASSERT(findtext(plan.blocker, "welded"), "The blocker must name the welded door: [plan.blocker]")
	TEST_ASSERT(findtext(plan.blocker, "([gap.x],[gap.y])"), "The blocker must give the door's coordinates: [plan.blocker]")

/// Checks that two tube stations joined by a tube give a route that rides it, when the walk is cut by a wall.
/datum/unit_test/ai_api_cyborg_tube_route

/datum/unit_test/ai_api_cyborg_tube_route/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)
	build_closet_wall_with_gap() // The gap is shut with a wall of closets below.
	allocate(/obj/structure/closet, locate(origin.x + 2, origin.y + 2, origin.z))
	var/turf/near_station_turf = locate(origin.x + 1, origin.y + 4, origin.z)
	var/turf/far_station_turf = locate(origin.x + 4, origin.y + 4, origin.z)
	var/obj/structure/transit_tube/station/dispenser/reverse/near_station = allocate(/obj/structure/transit_tube/station/dispenser/reverse/flipped, near_station_turf)
	near_station.setDir(NORTH)
	near_station.init_tube_dirs()
	var/obj/structure/transit_tube/station/dispenser/reverse/far_station = allocate(/obj/structure/transit_tube/station/dispenser/reverse, far_station_turf)
	far_station.setDir(SOUTH)
	far_station.init_tube_dirs()
	for(var/offset in 2 to 3)
		var/obj/structure/transit_tube/horizontal/piece = allocate(/obj/structure/transit_tube/horizontal, locate(origin.x + offset, origin.y + 4, origin.z))
		piece.init_tube_dirs()

	TEST_ASSERT_EQUAL(ai_api_cyborg_tube_destination(near_station), far_station, "A pod from the near station must stop at the far one.")
	var/turf/goal = locate(origin.x + 4, origin.y + 2, origin.z)
	var/datum/ai_api_cyborg_route/plan = ai_api_test_plan_route(borg, goal)
	TEST_ASSERT(!plan.refusal, "A route by tube must be planned: [plan.refusal]")
	TEST_ASSERT_EQUAL(plan.tube_from, near_station, "The plan must board the near station.")
	TEST_ASSERT_EQUAL(plan.tube_to, far_station, "The plan must get out at the far station.")
	var/tube_legs = 0
	for(var/list/leg as anything in plan.legs)
		if(istype(leg[2], /obj/structure/transit_tube/station))
			tube_legs++
	TEST_ASSERT_EQUAL(tube_legs, 1, "The ride must be a leg of the walk.")
	TEST_ASSERT(findtext(plan.describe_tube(), "riding the transit tube"), "The plan must say it rides the tube: [plan.describe_tube()]")
