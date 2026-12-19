/**
 * Explains routes: which closed doors lie on a path and whether the cyborg can get through them, and why no route exists.
 *
 * A cyborg can open firelocks and airlocks, and can unbolt airlocks (as a player cyborg clicks them). It cannot pass
 * doors that are welded or unpowered, blast doors and shutters, emagged firelocks, or bolted airlocks whose bolts it cannot raise.
 */

/// Returns how a door is named in results: its name, where it is and which area it is in.
/proc/ai_api_cyborg_door_label(obj/machinery/door/door)
	return "[strip_html_simple(door.name, AI_API_BORG_MAX_QUERY_LENGTH)] at [ai_api_cyborg_coordinate_text(door)] in [strip_html_simple(get_area_name(door, TRUE), AI_API_BORG_MAX_QUERY_LENGTH)]"

/// Returns why the cyborg with this access cannot get through the door, or null if it can (it is open, opens by itself, or the walk will open it).
/proc/ai_api_cyborg_door_problem(obj/machinery/door/door, list/access)
	if(!door.density)
		return null
	if(door.welded)
		return "welded shut: only a welder opens it"
	if(!door.hasPower())
		return door.locked ? "bolted and unpowered, so its bolts cannot be raised" : "unpowered"
	if(istype(door, /obj/machinery/door/poddoor))
		return "a blast door or shutter that only its button or your AI opens"
	if(istype(door, /obj/machinery/door/firedoor))
		return (door.obj_flags & EMAGGED) ? "an emagged firelock that ignores you" : null
	if(!door.check_access_list(access))
		return "needs access you lack"
	if(door.locked)
		return ai_api_cyborg_unbolt_problem(door)
	return null

/// Returns why the cyborg cannot raise the bolts of the bolted door, or null if it can. Bolts are raised with the airlock's own control click.
/proc/ai_api_cyborg_unbolt_problem(obj/machinery/door/door)
	var/obj/machinery/door/airlock/airlock = door
	if(!istype(airlock))
		return "bolted"
	if(airlock.obj_flags & EMAGGED)
		return "bolted and emagged, so its controls are dead"
	if(airlock.wires.is_cut(WIRE_BOLTS))
		return "bolted and its bolt wire is cut, so the bolts cannot be raised"
	if(!airlock.canAIControl())
		return "bolted and AI control is disabled on it"
	return null

/// Returns TRUE if the closed door does not open by being walked into: firelocks, bolted airlocks, airlocks with the ID scanner disabled.
/proc/ai_api_cyborg_door_needs_help(obj/machinery/door/door)
	if(!door.density)
		return FALSE
	if(istype(door, /obj/machinery/door/firedoor))
		return TRUE
	return door.locked || door.id_scan_hacked()

/// Returns list(entries, blockers) for the closed doors on the path in order: entries are "door at (x,y) in Area: problem or what happens", blockers only those with a problem.
/proc/ai_api_cyborg_describe_doors(list/path, list/access)
	var/list/entries = list()
	var/list/blockers = list()
	for(var/turf/step as anything in path)
		for(var/obj/machinery/door/door in step)
			if(!door.density)
				continue
			var/problem = ai_api_cyborg_door_problem(door, access)
			var/place = ai_api_cyborg_door_label(door)
			if(problem)
				entries += "[place]: [problem]"
				blockers += "[place] is [problem]"
				continue
			entries += "[place]: [ai_api_cyborg_door_needs_help(door) ? "you open it as you walk" : "opens for you"]"
	return list(entries, blockers)

/// Returns a short explanation for the model of why the cyborg cannot walk to the goal, with what to do about it.
/proc/ai_api_cyborg_describe_blockage(mob/living/silicon/robot/borg, turf/goal)
	var/datum/ai_api_cyborg_route/plan = ai_api_cyborg_plan_route(borg, goal)
	if(plan.refusal)
		return plan.refusal
	if(plan.partial_to)
		return plan.describe_partial(TRUE)
	var/culprit = ai_api_cyborg_describe_path_blocker(borg, plan.path)
	if(culprit)
		return "A route of [length(plan.path)] steps exists, but the walk was cut off: [culprit] If you cannot get past it, mark that tile with cyborg_mark_blocked and call cyborg_move_to again for a route around it."
	return "A route of [length(plan.path)] steps exists, but the walk was cut off and nothing on it blocks you now. Try cyborg_move_to again; if it repeats, look with cyborg_look and tell your AI on binary where you are stuck. If you know the tile you cannot enter, mark it with cyborg_mark_blocked and call cyborg_move_to again."
