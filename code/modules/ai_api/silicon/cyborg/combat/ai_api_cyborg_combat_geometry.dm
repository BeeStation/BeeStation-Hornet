/**
 * Geometry for fighting from cover: what a laser passes, where a creature can walk, and which tiles are narrow.
 * All of it is bounded and cheap, so tools can call it a few dozen times.
 */

/// Returns AI_API_FIRE_LINE_CLEAR, _GLASS (clear, but through glass or a grille) or _BLOCKED for a laser from one tile to another.
/proc/ai_api_cyborg_combat_fire_line(turf/start, turf/finish)
	var/crossed_glass = FALSE
	var/list/line = get_line(start, finish)
	for(var/i in 1 to length(line))
		var/turf/step = line[i]
		var/is_end = (i == 1 || i == length(line))
		if(step.density)
			return AI_API_FIRE_LINE_BLOCKED
		for(var/atom/movable/blocker in step)
			if(!blocker.density || (is_end && ismob(blocker)))
				continue
			if(ismob(blocker))
				return AI_API_FIRE_LINE_BLOCKED // A creature in the way takes the shot.
			if(ai_api_cyborg_combat_is_glass(blocker))
				crossed_glass = TRUE
				continue
			if(blocker.pass_flags_self & AI_API_BORG_LASER_PASS_FLAGS)
				continue
			return AI_API_FIRE_LINE_BLOCKED
	return crossed_glass ? AI_API_FIRE_LINE_GLASS : AI_API_FIRE_LINE_CLEAR

/// Returns TRUE if a laser flies through the thing because it is transparent: a window, or a door that is not opaque.
/proc/ai_api_cyborg_combat_is_glass(atom/movable/blocker)
	if(blocker.pass_flags_self & PASSTRANSPARENT)
		return TRUE
	return istype(blocker, /obj/machinery/door) && !blocker.opacity

/// Returns TRUE if a creature can walk from one tile to the next one in that direction. Closed doors count as passable, as they can be opened.
/proc/ai_api_cyborg_combat_can_step(turf/start, turf/next, atom/movable/mover, direction)
	if(next.density)
		return FALSE
	for(var/obj/blocker in next)
		if(!blocker.density || istype(blocker, /obj/machinery/door))
			continue
		if(!blocker.CanPass(mover, get_dir(next, start)))
			return FALSE
	for(var/obj/leaving in start)
		if((leaving.flags_1 & ON_BORDER_1) && leaving.density && leaving.dir == direction)
			return FALSE
	return TRUE

/// Returns how many steps a creature needs to walk from one tile to another, or null if there is no walk within the depth and node limits.
/proc/ai_api_cyborg_combat_walk_steps(turf/start, turf/goal, atom/movable/mover)
	if(start == goal)
		return 0
	var/list/steps_to = list()
	steps_to[start] = 0
	var/list/frontier = list(start)
	var/index = 1
	while(index <= length(frontier) && length(steps_to) < AI_API_BORG_COMBAT_WALK_NODES)
		var/turf/here = frontier[index]
		index++
		var/steps = steps_to[here]
		if(steps >= AI_API_BORG_COMBAT_WALK_DEPTH)
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(here, direction)
			if(!next || !isnull(steps_to[next]) || !ai_api_cyborg_combat_can_step(here, next, mover, direction))
				continue
			if(next == goal)
				return steps + 1
			steps_to[next] = steps + 1
			frontier += next
	return null

/// Returns TRUE if a creature can walk across the tile: no wall and no solid object, doors aside. Window panes on a tile edge are ignored.
/proc/ai_api_cyborg_combat_walkable(turf/spot)
	if(!spot || spot.density)
		return FALSE
	for(var/obj/thing in spot)
		if(thing.density && !(thing.flags_1 & ON_BORDER_1) && !istype(thing, /obj/machinery/door))
			return FALSE
	return TRUE

/// Returns "north-south corridor" or "east-west corridor" if the tile is one tile wide, a creature passing it from one open end to the other, else null.
/proc/ai_api_cyborg_combat_choke_kind(turf/spot)
	var/open_north = ai_api_cyborg_combat_walkable(get_step(spot, NORTH))
	var/open_south = ai_api_cyborg_combat_walkable(get_step(spot, SOUTH))
	var/open_east = ai_api_cyborg_combat_walkable(get_step(spot, EAST))
	var/open_west = ai_api_cyborg_combat_walkable(get_step(spot, WEST))
	if(open_north && open_south && !open_east && !open_west)
		return "north-south corridor"
	if(open_east && open_west && !open_north && !open_south)
		return "east-west corridor"
	return null

/// Returns the open standable neighbours (north, south, east, west) of a tile, not counting one tile that is about to be blocked.
/proc/ai_api_cyborg_combat_open_neighbours(turf/spot, turf/ignored)
	var/list/open = list()
	for(var/direction in GLOB.cardinals)
		var/turf/next = get_step(spot, direction)
		if(next && next != ignored && ai_api_cyborg_combat_walkable(next) && !isspaceturf(next))
			open += next
	return open
