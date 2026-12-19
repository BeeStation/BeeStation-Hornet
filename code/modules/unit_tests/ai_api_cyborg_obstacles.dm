/// A route goes around plastic flaps, or says which flaps stop it and where, and the walk-failure text names the blocker.
/datum/unit_test/ai_api_cyborg_obstacles

/datum/unit_test/ai_api_cyborg_obstacles/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/turf/far_corner = run_loc_floor_top_right
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)
	var/turf/flap_turf = get_step(origin, EAST)
	var/obj/structure/plasticflaps/flaps = allocate(/obj/structure/plasticflaps, flap_turf)
	TEST_ASSERT(!flaps.CanPass(borg, WEST), "The premise: a standing robot cannot pass plastic flaps.")
	TEST_ASSERT_EQUAL(ai_api_cyborg_obstacle_on(borg, flap_turf, origin), flaps, "The search must see the flaps as an obstacle for the cyborg.")
	var/turf/goal = get_step(flap_turf, EAST)
	var/datum/ai_api_cyborg_route/plan = ai_api_cyborg_plan_route(borg, goal)
	TEST_ASSERT(!(flap_turf in plan.path), "A route must not walk through plastic flaps.")
	TEST_ASSERT(plan.avoided_obstacle, "A plan that kept flaps out must say so, so the walk follows it instead of the pathfinder.")
	check_cutoff_text(borg, flap_turf)
	check_sealed(borg, origin, far_corner)

/// With the flaps across the whole room, the route is refused or partial, and says what stops it.
/datum/unit_test/ai_api_cyborg_obstacles/proc/check_sealed(mob/living/silicon/robot/borg, turf/origin, turf/far_corner)
	var/column_x = origin.x + 1
	for(var/row_y in origin.y to far_corner.y)
		var/turf/column_turf = locate(column_x, row_y, origin.z)
		if(!(locate(/obj/structure/plasticflaps) in column_turf))
			allocate(/obj/structure/plasticflaps, column_turf)
	var/turf/goal = locate(min(column_x + 1, far_corner.x), origin.y, origin.z)
	var/datum/ai_api_cyborg_route/plan = ai_api_cyborg_plan_route(borg, goal)
	for(var/turf/step as anything in plan.path)
		TEST_ASSERT(!(locate(/obj/structure/plasticflaps) in step), "No planned step may be on plastic flaps.")
	var/stopped_text = plan.refusal || plan.blocker
	if(stopped_text)
		TEST_ASSERT(findtext(stopped_text, "plastic flaps") || findtext(stopped_text, "sealed"), "A route stopped by flaps must name them: [stopped_text]")

/// The text for a walk that was cut off names the flaps with their coordinates and a way on.
/datum/unit_test/ai_api_cyborg_obstacles/proc/check_cutoff_text(mob/living/silicon/robot/borg, turf/flap_turf)
	var/text = ai_api_cyborg_describe_path_blocker(borg, list(flap_turf))
	TEST_ASSERT(!isnull(text), "A path through flaps must have a blocker.")
	TEST_ASSERT(findtext(text, "plastic flaps at ([flap_turf.x],[flap_turf.y])"), "The text must name the flaps and where they are: [text]")
	TEST_ASSERT(findtext(text, "To get past"), "The text must say what to do: [text]")
	TEST_ASSERT_NULL(ai_api_cyborg_describe_path_blocker(borg, list(get_step(flap_turf, NORTH))), "A free tile must not be named as a blocker.")

/// The mark-blocked tool: routes avoid a marked tile, marks lapse, the cap holds, and seconds 0 clears.
/datum/unit_test/ai_api_cyborg_marks

/datum/unit_test/ai_api_cyborg_marks/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)
	var/datum/ai_api_brain/cyborg/brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = borg
	borg.ai_api_brain = brain
	var/datum/ai_api_tool/borg_action/mark_blocked/tool = allocate(/datum/ai_api_tool/borg_action/mark_blocked)
	var/turf/middle = get_step(origin, EAST)
	var/turf/goal = get_step(middle, EAST)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("tile" = "[middle.x],[middle.y]"))
	TEST_ASSERT(!result.is_error, "Marking a tile must work: [result.text]")
	TEST_ASSERT(findtext(result.text, "cyborg_move_to"), "The result must suggest planning again: [result.text]")
	TEST_ASSERT(brain.blocked_marks.is_marked(middle), "The tile must be marked.")
	var/datum/ai_api_cyborg_route/plan = ai_api_cyborg_plan_route(borg, goal)
	TEST_ASSERT(!(middle in plan.path), "A route must avoid a marked tile.")
	TEST_ASSERT(plan.avoided_obstacle, "A route around a mark must be walked along its own tiles.")
	check_expiry_and_clear(tool, brain, middle)
	check_cap(tool, brain, origin)
	check_bad_input(tool, brain)
	brain.pawn = null
	borg.ai_api_brain = null

/// A lapsed mark is dropped, and seconds 0 clears a mark.
/datum/unit_test/ai_api_cyborg_marks/proc/check_expiry_and_clear(datum/ai_api_tool/borg_action/mark_blocked/tool, datum/ai_api_brain/cyborg/brain, turf/middle)
	brain.blocked_marks.expiry[middle] = world.time - 1
	TEST_ASSERT(!brain.blocked_marks.is_marked(middle), "A lapsed mark must not hold.")
	TEST_ASSERT_EQUAL(length(brain.blocked_marks.expiry), 0, "A lapsed mark must be dropped.")
	tool.execute(brain, list("tile" = "[middle.x],[middle.y]"))
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("tile" = "[middle.x],[middle.y]", "seconds" = 0))
	TEST_ASSERT(!result.is_error && !brain.blocked_marks.is_marked(middle), "Seconds 0 must clear the mark: [result.text]")
	tool.execute(brain, list("tile" = "[middle.x],[middle.y]"))
	result = tool.execute(brain, list("tile" = AI_API_BORG_MARK_ALL, "seconds" = 0))
	TEST_ASSERT(!result.is_error && !length(brain.blocked_marks.expiry), "\"all\" with seconds 0 must clear every mark: [result.text]")

/// Only so many marks may be held.
/datum/unit_test/ai_api_cyborg_marks/proc/check_cap(datum/ai_api_tool/borg_action/mark_blocked/tool, datum/ai_api_brain/cyborg/brain, turf/origin)
	for(var/index in 1 to AI_API_BORG_MARK_MAX_COUNT)
		TEST_ASSERT(brain.blocked_marks.add(locate(origin.x + index, origin.y, origin.z), 100), "Marks under the cap must be accepted.")
	var/turf/extra = locate(origin.x, origin.y + 1, origin.z)
	TEST_ASSERT(!brain.blocked_marks.add(extra, 100), "A mark over the cap must be refused.")
	brain.blocked_marks.clear_all()

/// A tile that is not a tile, a bad time and your own tile are errors.
/datum/unit_test/ai_api_cyborg_marks/proc/check_bad_input(datum/ai_api_tool/borg_action/mark_blocked/tool, datum/ai_api_brain/cyborg/brain)
	TEST_ASSERT(tool.execute(brain, list("tile" = "nonsense words")).is_error, "A text that names no tile must be an error.")
	TEST_ASSERT(tool.execute(brain, list("tile" = "north", "seconds" = AI_API_BORG_MARK_MAX_SECONDS + 1)).is_error, "A time over the maximum must be an error.")
	var/turf/here = get_turf(brain.pawn)
	TEST_ASSERT(tool.execute(brain, list("tile" = "[here.x],[here.y]")).is_error, "Marking your own tile must be an error.")
