/**
 * Plans a walk without the pathfinder: a flood fill over the tiles a cyborg can stand on that treats doors as
 * the cyborg treats them. The pathfinder sees a closed firelock or a bolted airlock as a wall, but a cyborg can
 * open both (the move opens them as it reaches them), so the plan goes through them and records each as a leg.
 *
 * The flood fill is tried without those doors first, so an open way is always preferred. If there is no way at
 * all it is repeated to find out why: blocked by doors the cyborg cannot pass, or unsafe tiles, or walls.
 */

/// The outcome of planning a walk: the tiles, the doors to open on the way, or why there is no way.
/datum/ai_api_cyborg_route
	/// Tiles to walk from the one after the start to the goal. Empty when already there or when refused.
	var/list/path = list()
	/// Doors the walk must open, in order: list(tile to stand on before it, the door, the tile of the door).
	var/list/legs = list()
	/// Why there is no route and what to do about it, or null if there is one.
	var/refusal

/// Returns the plan for walking the cyborg to the goal tile.
/proc/ai_api_cyborg_plan_route(mob/living/silicon/robot/borg, turf/goal)
	var/datum/ai_api_cyborg_route/plan = new
	var/turf/start = get_turf(borg)
	if(!start || !goal || start.z != goal.z)
		plan.refusal = "No route: the destination is not on your level. Pick a place on your own level (cyborg_list_areas)."
		return plan
	if(start == goal)
		return plan
	var/goal_hazard = ai_api_cyborg_tile_hazard(borg, goal)
	if(goal_hazard)
		plan.refusal = "Destination unsafe: [ai_api_cyborg_coordinate_text(goal)] is [goal_hazard]. Wait for it to clear (cyborg_look), or pick another place (cyborg_list_areas)."
		return plan
	var/list/access = ai_api_cyborg_access(borg)
	for(var/flags in list(0, AI_API_BORG_ROUTE_ASSISTED_DOORS))
		plan.path = ai_api_cyborg_flood_path(borg, start, goal, access, flags)
		if(length(plan.path))
			plan.legs = ai_api_cyborg_door_legs(start, plan.path)
			return plan
	plan.refusal = ai_api_cyborg_diagnose_route(borg, start, goal, access)
	return plan

/// Returns the turfs of a path from the start to the goal, start excluded, found by a flood fill. Empty if there is none within the node limit.
/proc/ai_api_cyborg_flood_path(mob/living/silicon/robot/borg, turf/start, turf/goal, list/access, flags)
	var/list/queue = list(start)
	var/list/came_from = list()
	came_from[start] = start
	var/head = 1
	while(head <= length(queue) && head <= AI_API_BORG_PLAN_MAX_NODES)
		var/turf/current = queue[head++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(!next || came_from[next])
				continue
			if(next != goal && !ai_api_cyborg_route_passable(borg, next, access, flags))
				continue
			came_from[next] = current
			if(next == goal)
				return ai_api_cyborg_unwind_path(came_from, start, goal)
			queue += next
	return list()

/// Returns the path from the start to the goal out of the flood fill's parent links, start excluded.
/proc/ai_api_cyborg_unwind_path(list/came_from, turf/start, turf/goal)
	var/list/path = list()
	var/turf/step = goal
	while(step && step != start)
		path.Insert(1, step)
		step = came_from[step]
	return path

/// Returns TRUE if the flood fill may enter the turf: no wall, no hazard (unless allowed), nothing solid but doors and creatures.
/proc/ai_api_cyborg_route_passable(mob/living/silicon/robot/borg, turf/candidate, list/access, flags)
	if(candidate.density)
		return FALSE
	if(!(flags & AI_API_BORG_ROUTE_HAZARDS) && ai_api_cyborg_tile_hazard(borg, candidate))
		return FALSE
	for(var/atom/movable/thing in candidate)
		if(!thing.density || ismob(thing))
			continue
		var/obj/machinery/door/door = thing
		if(!istype(door) || !ai_api_cyborg_door_passable(door, access, flags))
			return FALSE
	return TRUE

/// Returns TRUE if the flood fill may go through the door with these flags.
/proc/ai_api_cyborg_door_passable(obj/machinery/door/door, list/access, flags)
	if(!door.density || (flags & AI_API_BORG_ROUTE_ALL_DOORS))
		return TRUE
	if(ai_api_cyborg_door_problem(door, access))
		return FALSE
	return !ai_api_cyborg_door_needs_help(door) || (flags & AI_API_BORG_ROUTE_ASSISTED_DOORS)

/// Returns the legs of a path: for each closed door the walk has to open, list(tile before it, the door, the tile of the door).
/proc/ai_api_cyborg_door_legs(turf/start, list/path)
	var/list/legs = list()
	var/turf/previous = start
	for(var/turf/step as anything in path)
		for(var/obj/machinery/door/door in step)
			if(ai_api_cyborg_door_needs_help(door))
				legs += list(list(previous, door, step))
				break
		previous = step
	return legs

/// Returns why there is no route, as the case, where, and what to try next.
/proc/ai_api_cyborg_diagnose_route(mob/living/silicon/robot/borg, turf/start, turf/goal, list/access)
	var/list/through_doors = ai_api_cyborg_flood_path(borg, start, goal, access, AI_API_BORG_ROUTE_ALL_DOORS)
	if(length(through_doors))
		var/list/blockers = ai_api_cyborg_describe_doors(through_doors, access)[2]
		if(!length(blockers))
			return "No route: a way of [length(through_doors)] steps exists but it is too long to plan, or something moved in it. Walk it in shorter steps with cyborg_move_to to a nearer place first."
		var/list/shown = blockers.Copy(1, min(length(blockers), AI_API_BORG_ROUTE_MAX_DOORS) + 1)
		return "Blocked by door: [english_list(shown)]. To get past: ask your AI on AI Private to open or unbolt it, or go another way by picking a different destination (cyborg_list_areas)."
	var/list/through_hazards = ai_api_cyborg_flood_path(borg, start, goal, access, AI_API_BORG_ROUTE_ALL_DOORS | AI_API_BORG_ROUTE_HAZARDS)
	if(length(through_hazards))
		return "Unsafe: every way there crosses [ai_api_cyborg_first_hazard(borg, through_hazards)]. Wait for it to clear (check with cyborg_look), ask your AI on AI Private, or pick another destination (cyborg_list_areas)."
	return "No route: the destination is sealed off by walls, space or solid objects. Ask your AI on AI Private for another way in, or pick another destination (cyborg_list_areas)."

/// Returns the first hazard on the path as "fire at (x,y) in Area".
/proc/ai_api_cyborg_first_hazard(mob/living/silicon/robot/borg, list/path)
	for(var/turf/step as anything in path)
		var/hazard = ai_api_cyborg_tile_hazard(borg, step)
		if(hazard)
			return "[hazard] at [ai_api_cyborg_coordinate_text(step)] in [strip_html_simple(get_area_name(step, TRUE), AI_API_BORG_MAX_QUERY_LENGTH)]"
	return "an unsafe tile"
