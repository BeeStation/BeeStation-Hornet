/**
 * The search that plans a walk, without the pathfinder: the cheapest way over the tiles a cyborg can stand on.
 *
 * A step costs 1, entering space costs more and a door the cyborg has to open costs more, so a way inside is
 * preferred over a shorter one outside or through a door. The search keeps everything it reached, so when the
 * goal is out of reach the planner can walk to the reached tile that is nearest to it.
 */

/// What a route search found: how it got to each tile it reached and at what cost, and whether the goal was one of them.
/datum/ai_api_cyborg_search
	/// Tile reached -> the tile before it. The start points at itself.
	var/list/came_from = list()
	/// Tile reached -> the cost of the cheapest way found to it.
	var/list/cost = list()
	/// TRUE if the goal was reached.
	var/reached_goal = FALSE
	/// TRUE if a structure the pathfinder walks through but a robot cannot pass (plastic flaps) was kept out of the search, so the walk must follow this plan instead of the pathfinder.
	var/avoided_obstacle = FALSE

/// Returns the search from the start: the cheapest way to the goal if there is one, and every tile reached either way (up to the node limit).
/proc/ai_api_cyborg_run_search(mob/living/silicon/robot/borg, turf/start, turf/goal, list/access, flags)
	var/datum/ai_api_cyborg_search/search = new
	search.came_from[start] = start
	search.cost[start] = 0
	var/list/buckets = list(list(start)) // Costs are small whole numbers, so the open tiles wait in one list per cost.
	var/visited = 0
	var/level = 0
	while(level < length(buckets))
		var/list/bucket = buckets[level + 1]
		for(var/turf/current as anything in bucket)
			if(search.cost[current] != level)
				continue // Reached again more cheaply.
			if(current == goal)
				search.reached_goal = TRUE
				return search
			if(++visited > AI_API_BORG_PLAN_MAX_NODES)
				return search
			for(var/direction in GLOB.cardinals)
				var/turf/next = get_step(current, direction)
				if(!next)
					continue
				var/step_cost = ai_api_cyborg_step_cost(borg, next, goal, access, flags, current, search)
				if(!step_cost)
					continue
				var/new_cost = level + step_cost
				var/old_cost = search.cost[next]
				if(!isnull(old_cost) && old_cost <= new_cost)
					continue
				search.cost[next] = new_cost
				search.came_from[next] = current
				while(length(buckets) <= new_cost)
					buckets += list(list())
				var/list/next_bucket = buckets[new_cost + 1]
				next_bucket += next
		level++
	return search

/// Returns the turfs of the way the search found to the tile, start excluded.
/proc/ai_api_cyborg_search_path(datum/ai_api_cyborg_search/search, turf/start, turf/end)
	var/list/path = list()
	var/turf/step = end
	while(step && step != start)
		path.Insert(1, step)
		step = search.came_from[step]
	return path

/// Returns what stepping from one tile onto the next costs, or 0 if the walk may not enter it. Notes in the search when a robot-blocking structure was refused.
/proc/ai_api_cyborg_step_cost(mob/living/silicon/robot/borg, turf/next, turf/goal, list/access, flags, turf/from, datum/ai_api_cyborg_search/search)
	if(!(flags & AI_API_BORG_ROUTE_IGNORE_OBSTACLES) && (ai_api_cyborg_marked_tile(borg, next) || (next != goal && ai_api_cyborg_obstacle_on(borg, next, from))))
		if(search)
			search.avoided_obstacle = TRUE
		return 0
	if(!ai_api_cyborg_route_passable(borg, next, access, flags, next == goal, from))
		return 0
	var/cost = 1
	if(isspaceturf(next))
		cost = AI_API_BORG_SPACE_STEP_COST
	for(var/obj/machinery/door/door in next)
		if(ai_api_cyborg_door_needs_help(door))
			cost += AI_API_BORG_DOOR_STEP_COST
			break
	return cost

/// Returns TRUE if the search may enter the turf from the tile before it: space the flags allow, no wall, no hazard (unless allowed), nothing solid but doors, creatures and things whose own CanPass lets the cyborg in (a railing from its open side). The goal itself only has to meet the space rule.
/proc/ai_api_cyborg_route_passable(mob/living/silicon/robot/borg, turf/candidate, list/access, flags, is_goal = FALSE, turf/from = null)
	if(isspaceturf(candidate) && !ai_api_cyborg_space_allowed(candidate, flags))
		return FALSE
	if(is_goal)
		return TRUE
	if(candidate.density)
		return FALSE
	if(!(flags & AI_API_BORG_ROUTE_HAZARDS) && ai_api_cyborg_route_hazard(borg, candidate))
		return FALSE
	for(var/atom/movable/thing in candidate)
		if(!thing.density || ismob(thing))
			continue
		var/obj/machinery/door/door = thing
		if(istype(door))
			if(!ai_api_cyborg_door_passable(door, access, flags))
				return FALSE
			continue
		if(!from || !thing.CanPass(borg, get_dir(candidate, from)))
			return FALSE
	return TRUE

/// Returns the hazard on the turf that rules it out of a route, as text, or null. Space is not one: the space flags say whether it can be entered.
/proc/ai_api_cyborg_route_hazard(mob/living/silicon/robot/borg, turf/candidate)
	if(isspaceturf(candidate))
		return null
	return ai_api_cyborg_tile_hazard(borg, candidate)

/// Returns TRUE if the search may go through the door with these flags.
/proc/ai_api_cyborg_door_passable(obj/machinery/door/door, list/access, flags)
	if(!door.density || (flags & AI_API_BORG_ROUTE_ALL_DOORS))
		return TRUE
	if(ai_api_cyborg_door_problem(door, access))
		return FALSE
	return !ai_api_cyborg_door_needs_help(door) || (flags & AI_API_BORG_ROUTE_ASSISTED_DOORS)
