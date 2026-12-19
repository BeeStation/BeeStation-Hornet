/**
 * Plans a walk without the pathfinder (see ai_api_cyborg_route_search.dm), as a job of the work subsystem (ai_api_cyborg_route_job.dm). The pathfinder sees a closed firelock or
 * a bolted airlock as a wall, but a cyborg can open both (the move opens them as it reaches them), so the plan goes
 * through them and records each as a leg. Space is walked where the cyborg can push off or has thrusters.
 *
 * A plan always goes as far as it can: if the goal cannot be reached, it goes to the reached tile nearest to it and
 * says what is in the way (ai_api_cyborg_route_partial.dm). Only a cyborg that cannot get any closer is refused.
 */

/// The outcome of planning a walk: the tiles, the doors to open on the way, or why there is no way.
/datum/ai_api_cyborg_route
	/// Tiles to walk from the one after the start to the end of the plan. Empty when already there or when refused.
	var/list/path = list()
	/// Doors the walk must open, in order: list(tile to stand on before it, the door, the tile of the door).
	var/list/legs = list()
	/// Where the walk started.
	var/turf/start
	/// Why there is no route and what to do about it, or null if there is one (a partial route is one).
	var/refusal
	/// The reached tile nearest to the goal when the goal itself cannot be reached, or null if the plan reaches the goal.
	var/turf/partial_to
	/// How many tiles short of the goal a partial plan ends.
	var/short_by = 0
	/// What stops the walk from reaching the goal, and how to get past it. Set for a partial plan or a refusal that has a cause.
	var/blocker
	/// Tiles of the path that are space.
	var/space_steps = 0
	/// The tube station the plan boards and the one it gets out at, or null if it rides no tube.
	var/obj/structure/transit_tube/station/tube_from
	var/obj/structure/transit_tube/station/tube_to
	/// Tiles of the path that are space with nothing to push off from: only thrusters get over them.
	var/bare_space_steps = 0
	/// Tiles of the path that are on fire: the walk crosses them because it has to.
	var/list/fire_tiles = list()
	/// TRUE if the search kept out a structure that stops robots but not the pathfinder, so the walk must follow this plan's tiles.
	var/avoided_obstacle = FALSE

/// Fills in what follows from the path: the doors to open and the space it crosses.
/datum/ai_api_cyborg_route/proc/finish(turf/from)
	legs = ai_api_cyborg_door_legs(from, path)
	var/list/counted = ai_api_cyborg_count_space(path)
	space_steps = counted[1]
	bare_space_steps = counted[2]
	fire_tiles = ai_api_cyborg_fire_tiles(path)

/// Returns TRUE if the walk needs the ion thrusters on: some of its space has nothing to push off from.
/datum/ai_api_cyborg_route/proc/needs_thrusters()
	return bare_space_steps > 0

/// Returns the sentence about a partial plan: where it ends, how short that is and what blocks the rest. Say would_move for a plan that is only being shown.
/datum/ai_api_cyborg_route/proc/describe_partial(would_move = FALSE)
	return "No full route; [would_move ? "would move" : "moving"] to [ai_api_cyborg_coordinate_text(partial_to)], the closest reachable tile, [short_by] tiles short. Blocked by: [blocker]"

/// Returns the sentences about what the walk crosses: its space and its fire. Say switched_on if the thrusters were just switched on for it.
/datum/ai_api_cyborg_route/proc/describe_crossings(switched_on = FALSE)
	return "[describe_space(switched_on)][describe_fire()]"

/// Returns a sentence naming the fire the walk crosses, or an empty text if it crosses none.
/datum/ai_api_cyborg_route/proc/describe_fire()
	if(!length(fire_tiles))
		return ""
	var/more = length(fire_tiles) > 1 ? " and [length(fire_tiles) - 1] more fire tile\s" : ""
	return " Crosses fire at [ai_api_cyborg_coordinate_text(fire_tiles[1])][more]: it is the only way, and you may burn."

/// Returns the tiles of the path that are on fire.
/proc/ai_api_cyborg_fire_tiles(list/path)
	var/list/burning = list()
	for(var/turf/tile as anything in path)
		if(ai_api_cyborg_tile_on_fire(tile))
			burning += tile
	return burning

/// Returns a sentence about the space the walk crosses and what it relies on, or an empty text if it crosses none. Say switched_on if the thrusters were just switched on for it.
/datum/ai_api_cyborg_route/proc/describe_space(switched_on = FALSE)
	if(!space_steps)
		return ""
	if(bare_space_steps)
		return " Crosses [space_steps] tiles of space on your ion thrusters[switched_on ? " (switched on for the walk)" : ""]."
	return " Crosses [space_steps] tiles of space, pushing off lattice, catwalk or walls beside you."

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
