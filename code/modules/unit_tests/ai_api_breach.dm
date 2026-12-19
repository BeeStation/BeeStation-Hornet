/// Returns the turf at an offset from the bottom left of the test room.
/datum/unit_test/proc/breach_turf(offset_x, offset_y)
	var/turf/origin = run_loc_floor_bottom_left
	return locate(origin.x + offset_x, origin.y + offset_y, origin.z)

/// Makes the middle tile of the test room space, and the tiles on the sides named in walled_dirs walls. Returns the middle tile.
/datum/unit_test/proc/build_breach_hole(list/walled_dirs = list())
	var/turf/hole = breach_turf(2, 2)
	hole.ChangeTurf(/turf/open/space)
	for(var/direction in GLOB.cardinals)
		var/turf/side = get_step(hole, direction)
		if(direction in walled_dirs)
			side.ChangeTurf(/turf/closed/wall)
	refresh_breach_adjacency(hole)
	return hole

/// Recalculates the air adjacency of the turf and the four around it, as the air system would after a change.
/datum/unit_test/proc/refresh_breach_adjacency(turf/middle)
	middle.immediate_calculate_adjacent_turfs()
	for(var/direction in GLOB.cardinals)
		var/turf/side = get_step(middle, direction)
		if(isopenturf(side))
			side.immediate_calculate_adjacent_turfs()

/// Puts the middle 3x3 of the test room back to iron floor, and the floors beside it to full air.
/datum/unit_test/proc/restore_breach_room()
	for(var/offset_x in 1 to 3)
		for(var/offset_y in 1 to 3)
			var/turf/place = breach_turf(offset_x, offset_y)
			place.ChangeTurf(/turf/open/floor/iron)

/// Checks that space with a wall on every side, like the space inside an area's bounds on the map, is not a breach.
/datum/unit_test/ai_api_breach_map_space

/datum/unit_test/ai_api_breach_map_space/Run()
	var/turf/hole = build_breach_hole(list(NORTH, SOUTH, EAST, WEST))
	TEST_ASSERT_NULL(ai_api_find_breach_floor(hole), "Space walled in on all sides must not be a breach.")
	restore_breach_room()

/// Checks that a new hole beside a floor that is venting or has lost its air is a breach, and that sealed-looking floor with full air is not.
/datum/unit_test/ai_api_breach_new_hole

/datum/unit_test/ai_api_breach_new_hole/Run()
	var/turf/hole = build_breach_hole(list(NORTH, SOUTH, EAST))
	var/turf/open/floor = get_step(hole, WEST)
	floor.excited = FALSE
	TEST_ASSERT_NULL(ai_api_find_breach_floor(hole), "A floor with full air that is not venting must not count.")
	floor.excited = TRUE
	TEST_ASSERT_EQUAL(ai_api_find_breach_floor(hole), floor, "A hole beside a venting floor must be a breach, and name that floor.")
	floor.excited = FALSE
	floor.air.remove_ratio(1)
	TEST_ASSERT_EQUAL(ai_api_find_breach_floor(hole), floor, "A hole beside a floor under the pressure limit must be a breach.")
	restore_breach_room()

/// Checks that a window between the floor and the space stops it being a breach.
/datum/unit_test/ai_api_breach_window

/datum/unit_test/ai_api_breach_window/Run()
	var/turf/hole = build_breach_hole(list(NORTH, SOUTH, EAST))
	var/turf/open/floor = get_step(hole, WEST)
	floor.excited = TRUE
	allocate(/obj/structure/window/reinforced/fulltile, floor)
	refresh_breach_adjacency(hole)
	TEST_ASSERT_NULL(ai_api_find_breach_floor(hole), "Space behind a sealed window must not be a breach.")
	restore_breach_room()

/// Checks that a breach need closes when the hole is patched, and is reported with the hole and the floor beside it.
/datum/unit_test/ai_api_breach_need_closes

/datum/unit_test/ai_api_breach_need_closes/Run()
	var/turf/hole = build_breach_hole(list(NORTH, SOUTH, EAST))
	var/turf/open/floor = get_step(hole, WEST)
	floor.excited = TRUE
	var/datum/ai_api_needs_board/board = new
	var/datum/ai_api_need/need = board.add_need(AI_API_NEED_ENGINEERING, "Hull breach", floor, AI_API_NEED_MODELS_ENGINEERING)
	need.breach_place = list(hole.x, hole.y, hole.z)
	TEST_ASSERT(need.is_breach_still_open(), "An open hole must keep its need open.")
	board.drop_closed_breaches()
	TEST_ASSERT_EQUAL(length(board.needs), 1, "An open breach must stay on the board.")
	hole.ChangeTurf(/turf/open/floor/plating)
	board.drop_closed_breaches()
	TEST_ASSERT_EQUAL(length(board.needs), 0, "A sealed breach must leave the board.")
	restore_breach_room()

/// Checks that a cyborg reporting a breach it cannot find has the need re-checked and dismissed, and not offered again.
/datum/unit_test/ai_api_breach_not_found

/datum/unit_test/ai_api_breach_not_found/Run()
	var/turf/hole = build_breach_hole(list(NORTH, SOUTH, EAST))
	var/turf/open/floor = get_step(hole, WEST)
	floor.excited = TRUE
	var/datum/ai_api_needs_board/board = new
	var/datum/ai_api_need/need = board.add_need(AI_API_NEED_ENGINEERING, "Hull breach", floor, AI_API_NEED_MODELS_ENGINEERING)
	need.breach_place = list(hole.x, hole.y, hole.z)
	TEST_ASSERT_EQUAL(board.report_not_found(need), "released", "The first report on a real breach must only hide the need.")
	TEST_ASSERT_EQUAL(length(board.get_open_needs("Engineering", floor)), 0, "A need nobody could find must be hidden for a while.")
	TEST_ASSERT_EQUAL(board.report_not_found(need), "closed", "The second report must close the need.")
	TEST_ASSERT_NULL(board.add_need(AI_API_NEED_ENGINEERING, "Hull breach", floor, AI_API_NEED_MODELS_ENGINEERING), "A dismissed need must not come back from the next scan.")
	restore_breach_room()

/// Checks that the scan job finishes in steps through the work subsystem's helper, reports a new breach with its tiles, and ignores walled-in space.
/datum/unit_test/ai_api_breach_scan_job

/datum/unit_test/ai_api_breach_scan_job/Run()
	var/turf/hole = build_breach_hole(list(NORTH, SOUTH, EAST))
	var/turf/open/floor = get_step(hole, WEST)
	floor.excited = TRUE
	var/turf/walled_hole = breach_turf(3, 3)
	walled_hole.ChangeTurf(/turf/open/space)
	for(var/direction in GLOB.cardinals)
		get_step(walled_hole, direction).ChangeTurf(/turf/closed/wall)
	var/datum/ai_api_needs_board/board = new
	var/datum/ai_api_work/needs_scan/job = new(board, list(get_area(hole)), FALSE)
	job.step_budget = 40
	TEST_ASSERT(SSai_api_work.run_to_completion(job), "The scan must finish within the step limit.")
	var/found_breach = FALSE
	for(var/list/finding as anything in job.findings)
		var/list/place = finding[5]
		if(!place)
			continue
		TEST_ASSERT(!(place[1] == walled_hole.x && place[2] == walled_hole.y), "Space walled in on all sides must not be reported.")
		if(place[1] == hole.x && place[2] == hole.y)
			found_breach = TRUE
			TEST_ASSERT_EQUAL(finding[3], floor, "The breach's target must be the floor beside the hole.")
			TEST_ASSERT(findtext(finding[2], ai_api_turf_coordinates(hole)) && findtext(finding[2], ai_api_turf_coordinates(floor)), "The text must give both tiles: [finding[2]]")
	TEST_ASSERT(found_breach, "The new hole must be reported.")
	board.apply_findings(job.findings)
	TEST_ASSERT(board.count_of_kind(AI_API_NEED_ENGINEERING) >= 1, "The finished scan must put the breach on the board.")
	for(var/direction in GLOB.cardinals)
		get_step(walled_hole, direction).ChangeTurf(/turf/open/floor/iron)
	walled_hole.ChangeTurf(/turf/open/floor/iron)
	restore_breach_room()
