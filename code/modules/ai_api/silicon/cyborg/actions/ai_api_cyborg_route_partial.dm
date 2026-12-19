/**
 * Partial plans: when the goal cannot be reached, walk to the reached tile nearest to it, and say what stops the rest.
 *
 * A transit tube ride is tried first if it gets closer (ai_api_cyborg_route_tubes.dm).
 *
 * The blocker is found by planning again as if nothing could stop the cyborg (every door, any space, hazards), and
 * taking the first tile of that way the real search did not reach.
 */

/// Fills in the plan when the goal is out of reach: the way to the nearest reached tile and the blocker, or a refusal if that tile is where the cyborg stands.
/proc/ai_api_cyborg_plan_partial(mob/living/silicon/robot/borg, datum/ai_api_cyborg_route/plan, datum/ai_api_cyborg_search/search, turf/goal, list/access, flags)
	var/turf/start = plan.start
	if(ai_api_cyborg_plan_via_tube(borg, plan, search, goal, access, flags))
		return
	var/turf/closest = ai_api_cyborg_closest_reached(search, start, goal)
	plan.blocker = ai_api_cyborg_describe_blocker(borg, search, start, goal, access, closest)
	if(closest == start)
		plan.refusal = "You cannot get any closer to [ai_api_cyborg_coordinate_text(goal)] by walking from here. Blocked by: [plan.blocker]"
		return
	plan.path = ai_api_cyborg_search_path(search, start, closest)
	plan.partial_to = closest
	plan.short_by = get_dist(closest, goal)
	plan.finish(start)

/// Returns the reached tile nearest to the goal by straight distance, the cheaper way to it among equals. Doorways are not chosen: standing in one blocks it.
/proc/ai_api_cyborg_closest_reached(datum/ai_api_cyborg_search/search, turf/start, turf/goal)
	var/turf/best = start
	var/best_distance = ai_api_cyborg_squared_distance(start, goal)
	var/best_cost = 0
	for(var/turf/tile as anything in search.came_from)
		var/distance = ai_api_cyborg_squared_distance(tile, goal)
		var/tile_cost = search.cost[tile]
		if(distance > best_distance || (distance == best_distance && tile_cost >= best_cost))
			continue
		if(locate(/obj/machinery/door) in tile)
			continue
		best = tile
		best_distance = distance
		best_cost = tile_cost
	return best

/// Returns the squared straight distance between two tiles.
/proc/ai_api_cyborg_squared_distance(turf/first, turf/second)
	return (first.x - second.x) ** 2 + (first.y - second.y) ** 2

/// Returns what stops the cyborg from getting past the nearest reached tile, and how to get further.
/proc/ai_api_cyborg_describe_blocker(mob/living/silicon/robot/borg, datum/ai_api_cyborg_search/search, turf/start, turf/goal, list/access, turf/closest)
	var/flags = AI_API_BORG_ROUTE_ALL_DOORS | AI_API_BORG_ROUTE_HAZARDS | AI_API_BORG_ROUTE_SPACE_ANY | AI_API_BORG_ROUTE_IGNORE_OBSTACLES
	var/datum/ai_api_cyborg_search/ideal = ai_api_cyborg_run_search(borg, start, goal, access, flags)
	if(!ideal.reached_goal)
		return ai_api_cyborg_describe_sealed(closest, goal)
	var/turf/previous = start
	for(var/turf/step as anything in ai_api_cyborg_search_path(ideal, start, goal))
		if(isnull(search.cost[step]))
			return ai_api_cyborg_describe_tile_blocker(borg, step, access, previous)
		previous = step
	return "the way is too long to plan, or something moved in it. Walk it in shorter steps with cyborg_move_to to a nearer place first."

/// Returns why the cyborg may not enter the tile of the way, coming from the tile before it: a door it cannot pass, a structure that stops robots, space, a hazard, or a solid thing.
/proc/ai_api_cyborg_describe_tile_blocker(mob/living/silicon/robot/borg, turf/tile, list/access, turf/from)
	for(var/obj/machinery/door/door in tile)
		var/problem = ai_api_cyborg_door_problem(door, access)
		if(problem)
			return "[ai_api_cyborg_door_label(door)] is [problem]. To get past: ask your AI on binary to open or unbolt it, or go another way by picking a different destination (cyborg_list_areas)."
	if(ai_api_cyborg_marked_tile(borg, tile))
		return "[ai_api_cyborg_coordinate_text(tile)] is a tile you marked as blocked. Clear it with cyborg_mark_blocked (seconds 0), or pick another destination."
	var/atom/obstacle = ai_api_cyborg_obstacle_on(borg, tile, from)
	if(obstacle)
		return ai_api_cyborg_describe_obstacle(obstacle)
	if(isspaceturf(tile))
		return "open space at [ai_api_cyborg_coordinate_text(tile)] with nothing to push off from. [ai_api_cyborg_space_advice()]"
	var/hazard = ai_api_cyborg_route_hazard(borg, tile)
	if(hazard)
		return "[hazard] at [ai_api_cyborg_coordinate_text(tile)] in [strip_html_simple(get_area_name(tile, TRUE), AI_API_BORG_MAX_QUERY_LENGTH)]. Wait for it to clear (check with cyborg_look), ask your AI on binary, or pick another destination."
	return "[ai_api_cyborg_describe_solid(tile)] at [ai_api_cyborg_coordinate_text(tile)]. Ask your AI on binary for another way in, or pick another destination (cyborg_list_areas)."

/// Returns what seals the way when even an unhindered cyborg could not get to the goal: the solid tile beside the nearest reached tile on the goal's side.
/proc/ai_api_cyborg_describe_sealed(turf/closest, turf/goal)
	var/turf/ahead = get_step_towards(closest, goal)
	if(!ahead)
		return "the edge of the map. Pick another destination (cyborg_list_areas)."
	return "[ai_api_cyborg_describe_solid(ahead)] at [ai_api_cyborg_coordinate_text(ahead)]: the destination is sealed off. Ask your AI on binary for another way in, or pick another destination (cyborg_list_areas)."

/// Returns the name of the solid thing on the tile: its wall, or the dense object on it.
/proc/ai_api_cyborg_describe_solid(turf/tile)
	if(tile.density)
		return "a wall ([strip_html_simple(tile.name, AI_API_BORG_MAX_QUERY_LENGTH)])"
	for(var/atom/movable/thing in tile)
		if(thing.density && !ismob(thing))
			return strip_html_simple(thing.name, AI_API_BORG_MAX_QUERY_LENGTH)
	return "a solid obstacle"
