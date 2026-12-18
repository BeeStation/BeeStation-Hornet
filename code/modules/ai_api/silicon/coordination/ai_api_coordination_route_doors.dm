/**
 * Door and flood-fill helpers of the route check.
 *
 * Own small copies, so the AI's route check does not depend on the cyborg's route code.
 */

/// Returns the turfs from the start to the goal (start excluded) by a flood fill that treats every door as passable. Empty if there is none within the node limit.
/proc/ai_api_route_path_ignoring_doors(turf/start, turf/goal)
	var/list/queue = list(start)
	var/list/came_from = list()
	came_from[start] = start
	var/head = 1
	while(head <= length(queue) && head <= AI_API_COORD_FLOOD_MAX_NODES)
		var/turf/current = queue[head++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(!next || came_from[next] || !ai_api_route_walkable(next))
				continue
			came_from[next] = current
			if(next == goal)
				return ai_api_route_unwind(came_from, start, goal)
			queue += next
	return list()

/// Returns whether a walker could stand on the tile if every door on it were open.
/proc/ai_api_route_walkable(turf/spot)
	if(spot.density || isspaceturf(spot))
		return FALSE
	for(var/atom/movable/thing as anything in spot)
		if(thing.density && !istype(thing, /obj/machinery/door) && !ismob(thing))
			return FALSE
	return TRUE

/// Returns the path from the start to the goal out of the flood fill's parent links, start excluded.
/proc/ai_api_route_unwind(list/came_from, turf/start, turf/goal)
	var/list/path = list()
	var/turf/step = goal
	while(step && step != start)
		path.Insert(1, step)
		step = came_from[step]
	return path

/// Returns one line per door on the path, in order and capped: name, coordinates, state and what the AI can do about it.
/proc/ai_api_route_door_lines(mob/living/silicon/ai/ai, mob/living/silicon/robot/borg, list/path)
	var/list/lines = list()
	var/total = 0
	var/datum/ai_api_handle_table/handles = ai_api_handle_table_of(ai)
	for(var/turf/step as anything in path)
		var/obj/machinery/door/door = ai_api_door_on_tile(step)
		if(!door)
			continue
		if(total++ < AI_API_COORD_MAX_DOORS)
			lines += "[strip_html_simple(door.name, AI_API_COORD_MAX_QUERY_LENGTH)] [ai_api_handle_tag(handles, door)] [ai_api_coord_text(door)] [ai_api_route_door_state(door, borg)][ai_api_route_ai_fix(ai, door)]"
	if(!total)
		return list("No doors on the way.")
	if(total > AI_API_COORD_MAX_DOORS)
		lines += "...and [total - AI_API_COORD_MAX_DOORS] more doors."
	return lines

/// Returns the state of the door for the cyborg: open, bolted, welded, unpowered, closed, or closed with a note that the cyborg lacks access.
/proc/ai_api_route_door_state(obj/machinery/door/door, mob/living/silicon/robot/borg)
	if(!door.density)
		return "open"
	if(door.locked)
		return "bolted"
	if(door.welded)
		return "welded"
	if(!door.hasPower())
		return "unpowered"
	if(!door.check_access_list(ai_api_cyborg_access(borg)))
		return "closed (cyborg lacks access)"
	return "closed"

/// Returns what the AI itself can do about a door that is not open, as text starting with " - ", or an empty text.
/proc/ai_api_route_ai_fix(mob/living/silicon/ai/ai, obj/machinery/door/door)
	if(!door.density)
		return ""
	var/obj/machinery/door/airlock/airlock = door
	if(!istype(airlock))
		return " - firelock: door_control \"x,y\" or ai_click"
	if(door.welded || !door.hasPower() || (door.obj_flags & EMAGGED) || !airlock.canAIControl(ai) || !airlock.allowed(ai))
		return " - you cannot open it"
	return door.locked ? " - door_control \"x,y\" unbolt, then open" : " - door_control \"x,y\" open"
