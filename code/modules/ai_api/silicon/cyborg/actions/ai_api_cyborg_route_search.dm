/**
 * The search that plans a walk, without the pathfinder: the cheapest way over the tiles a cyborg can stand on.
 *
 * A step costs 1, entering space costs more and a door the cyborg has to open costs more, so a way inside is
 * preferred over a shorter one outside or through a door. The search keeps everything it reached, so when the
 * goal is out of reach the planner can walk to the reached tile that is nearest to it.
 */

/// A route search that can be paused between calls to advance(): what it found so far (how it got to each tile and at what cost), and where it stopped.
/datum/ai_api_cyborg_search
	/// Tile reached -> the tile before it. The start points at itself.
	var/list/came_from = list()
	/// Tile reached -> the cost of the cheapest way found to it.
	var/list/cost = list()
	/// TRUE if the goal was reached.
	var/reached_goal = FALSE
	/// TRUE if a structure the pathfinder walks through but a robot cannot pass (plastic flaps) or a tile the cyborg marked was kept out of the search, so the walk must follow this plan instead of the pathfinder.
	var/avoided_obstacle = FALSE
	/// TRUE once the search has nothing more to do: it reached the goal or ran out of tiles or node budget.
	var/finished = FALSE
	/// The cyborg the search is for, who decides which tiles are passable.
	var/mob/living/silicon/robot/borg
	/// The tile the search aims at, or null to reach everything.
	var/turf/goal
	/// The access the cyborg's doors are judged by.
	var/list/access
	/// AI_API_BORG_ROUTE_* flags: what the search may walk through.
	var/flags = 0
	/// Open tiles waiting to be expanded, in one list per cost (costs are small whole numbers). Index is cost + 1.
	var/list/buckets
	/// The cost level being expanded.
	var/level = 0
	/// Index of the next tile to expand in the bucket of the current level.
	var/position = 1
	/// Tiles expanded so far.
	var/visited = 0
	/// The tile to get away from, or null for a search that aims at a goal.
	var/turf/danger
	/// The areas of the danger: an escape tile outside them is preferred.
	var/list/danger_areas
	/// How far from the danger, in tiles, an escape tile must be.
	var/escape_distance = 0
	/// The tile the escape search chose, or null.
	var/turf/escape_to
	/// A far enough tile that is still in the danger's area, kept in case none outside it is found soon, and the cost level where it was found.
	var/turf/escape_fallback
	var/fallback_level = 0

/// Sets the search up to run from the start. Nothing is searched until advance() is called.
/datum/ai_api_cyborg_search/proc/begin(mob/living/silicon/robot/new_borg, turf/start, turf/new_goal, list/new_access, new_flags)
	borg = new_borg
	goal = new_goal
	access = new_access
	flags = new_flags
	came_from[start] = start
	cost[start] = 0
	buckets = list(list(start))

/// Expands at most budget tiles. Returns TRUE when the search is finished.
/datum/ai_api_cyborg_search/proc/advance(budget)
	if(finished)
		return TRUE
	var/expanded = 0
	while(level < length(buckets))
		var/list/bucket = buckets[level + 1]
		while(position <= length(bucket))
			var/turf/current = bucket[position++]
			if(cost[current] != level)
				continue // Reached again more cheaply.
			if(current == goal)
				reached_goal = TRUE
				finished = TRUE
				return TRUE
			if(danger && note_escape(current))
				return TRUE
			if(++visited > AI_API_BORG_PLAN_MAX_NODES)
				if(escape_fallback)
					settle_escape(escape_fallback)
				finished = TRUE
				return TRUE
			expand(current)
			if(++expanded >= budget)
				return FALSE
		level++
		position = 1
		if(escape_fallback && level > fallback_level + AI_API_BORG_ESCAPE_AREA_SLACK)
			settle_escape(escape_fallback)
			return TRUE
	if(escape_fallback)
		settle_escape(escape_fallback)
	finished = TRUE
	return TRUE

/// Makes the search look for a tile at least distance tiles from the danger instead of a goal. The first one found, which is the cheapest to walk to, wins; one outside the danger's areas is preferred.
/datum/ai_api_cyborg_search/proc/seek_escape(turf/new_danger, list/new_danger_areas, new_distance)
	danger = new_danger
	danger_areas = new_danger_areas
	escape_distance = new_distance

/// Looks at a tile the escape search expanded. Returns TRUE if it is the escape and the search is over.
/datum/ai_api_cyborg_search/proc/note_escape(turf/current)
	if(get_dist(current, danger) < escape_distance || isspaceturf(current) || !ai_api_cyborg_can_stand_on(borg, current))
		return FALSE
	if(get_area(current) in danger_areas)
		if(!escape_fallback)
			escape_fallback = current
			fallback_level = level
		return FALSE
	settle_escape(current)
	return TRUE

/// Ends the escape search with the chosen tile.
/datum/ai_api_cyborg_search/proc/settle_escape(turf/chosen)
	escape_to = chosen
	reached_goal = TRUE
	finished = TRUE

/// Adds the tiles around the tile that the walk may enter to the open tiles, if they are reached cheaper than before.
/datum/ai_api_cyborg_search/proc/expand(turf/current)
	for(var/direction in GLOB.cardinals)
		var/turf/next = get_step(current, direction)
		if(!next)
			continue
		var/step_cost = ai_api_cyborg_step_cost(borg, next, goal, access, flags, current, src)
		if(!step_cost)
			continue
		var/new_cost = level + step_cost
		var/old_cost = cost[next]
		if(!isnull(old_cost) && old_cost <= new_cost)
			continue
		cost[next] = new_cost
		came_from[next] = current
		while(length(buckets) <= new_cost)
			buckets += list(list())
		var/list/next_bucket = buckets[new_cost + 1]
		next_bucket += next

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
	if(ai_api_cyborg_tile_on_fire(next))
		cost += AI_API_BORG_FIRE_STEP_COST
	if(isspaceturf(next))
		cost = AI_API_BORG_SPACE_STEP_COST
	for(var/obj/machinery/door/door in next)
		if(ai_api_cyborg_door_needs_help(door))
			cost += AI_API_BORG_DOOR_STEP_COST
			break
	return cost

/// Returns TRUE if the search may enter the turf from the tile before it: space the flags allow, no wall, no hazard but fire (unless allowed), nothing solid but doors, creatures and things whose own CanPass lets the cyborg in (a railing from its open side). The goal itself only has to meet the space rule.
/proc/ai_api_cyborg_route_passable(mob/living/silicon/robot/borg, turf/candidate, list/access, flags, is_goal = FALSE, turf/from = null)
	if(isspaceturf(candidate) && !ai_api_cyborg_space_allowed(candidate, flags))
		return FALSE
	if(is_goal)
		return TRUE
	if(candidate.density)
		return FALSE
	var/hazard = ai_api_cyborg_route_hazard(borg, candidate)
	if(hazard && hazard != AI_API_BORG_HAZARD_FIRE && !(flags & AI_API_BORG_ROUTE_HAZARDS))
		return FALSE // A fire is crossed at a cost (ai_api_cyborg_step_cost); any other hazard is a wall.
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
