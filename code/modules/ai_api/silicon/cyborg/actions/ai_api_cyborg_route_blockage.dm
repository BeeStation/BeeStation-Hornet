/**
 * Explains routes: which closed doors lie on a path and whether the cyborg can open them, and why no route exists.
 *
 * The pathfinder only says "no path". To say why, a plain flood fill that treats every door as passable finds the
 * way the cyborg would take if the doors let it, and the doors on that way are the blockers.
 */

/// Returns why the cyborg with this access cannot get through the door, or null if it can (it is open, or it will open for the cyborg).
/proc/ai_api_cyborg_door_problem(obj/machinery/door/door, list/access)
	if(!door.density)
		return null
	if(door.locked)
		return "bolted"
	if(door.welded)
		return "welded shut"
	if(!door.hasPower())
		return "unpowered"
	if(!door.check_access_list(access))
		return "needs access you lack"
	return null

/// Returns list(entries, blockers) for the closed doors on the path in order: entries are "name (area): problem or can open", blockers only those with a problem.
/proc/ai_api_cyborg_describe_doors(list/path, list/access)
	var/list/entries = list()
	var/list/blockers = list()
	for(var/turf/step as anything in path)
		for(var/obj/machinery/door/door in step)
			if(!door.density)
				continue
			var/problem = ai_api_cyborg_door_problem(door, access)
			var/place = "[strip_html_simple(door.name, AI_API_BORG_MAX_QUERY_LENGTH)] ([strip_html_simple(get_area_name(door, TRUE), AI_API_BORG_MAX_QUERY_LENGTH)])"
			entries += "[place]: [problem || "you can open it"]"
			if(problem)
				blockers += "[place] is [problem]"
	return list(entries, blockers)

/// Returns the turfs of a path from the start to the goal, start excluded, found by a flood fill that passes through doors. Empty if there is none within the node limit.
/proc/ai_api_cyborg_path_ignoring_doors(turf/start, turf/goal)
	var/list/queue = list(start)
	var/list/came_from = list()
	came_from[start] = start
	var/head = 1
	while(head <= length(queue) && head <= AI_API_BORG_DIAGNOSE_MAX_NODES)
		var/turf/current = queue[head++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(!next || came_from[next])
				continue
			if(next != goal && !ai_api_cyborg_door_ignoring_passable(next))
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

/// Returns TRUE if the flood fill may enter the turf: open floor with nothing solid on it except doors and creatures.
/proc/ai_api_cyborg_door_ignoring_passable(turf/candidate)
	if(candidate.density || isspaceturf(candidate))
		return FALSE
	for(var/atom/movable/thing in candidate)
		if(thing.density && !ismob(thing) && !istype(thing, /obj/machinery/door))
			return FALSE
	return TRUE

/// Returns a short explanation for the model of why the cyborg cannot walk to the goal, with what to do about it.
/proc/ai_api_cyborg_describe_blockage(mob/living/silicon/robot/borg, turf/goal)
	var/turf/start = get_turf(borg)
	if(!start || !goal || start.z != goal.z)
		return "The destination is not on your level."
	var/list/path = ai_api_cyborg_path_ignoring_doors(start, goal)
	if(!length(path))
		return "No walkable route exists even through doors: it is sealed off by walls, space or solid objects. Pick another destination, or ask your AI on AI Private for another way in."
	var/list/blockers = ai_api_cyborg_describe_doors(path, borg.get_access())[2]
	if(!length(blockers))
		return "The route is longer than the pathfinder allows or something solid stands in it. Move in shorter steps with cyborg_move_to, or look with cyborg_look."
	var/list/shown = blockers.Copy(1, min(length(blockers), AI_API_BORG_ROUTE_MAX_DOORS) + 1)
	return "On the way [english_list(shown)]. Ask your AI on AI Private to open or unbolt it, use cyborg_door_control if you can see it, or pick another way."
