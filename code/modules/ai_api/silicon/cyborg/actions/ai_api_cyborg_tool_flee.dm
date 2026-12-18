/// Runs away from something to a tile out of its way.
/datum/ai_api_tool/borg_action/flee
	name = "cyborg_flee"
	description = "Run away from a threat you can see to a tile well away from it, out of its view if possible. Gives up after 30 seconds. Returns at once; you are told when you arrive or fail."

/datum/ai_api_tool/borg_action/flee/build_input_schema()
	return make_schema(list("threat" = text_property("Name of the creature or thing to get away from.", AI_API_BORG_MAX_QUERY_LENGTH)), list("threat"))

/datum/ai_api_tool/borg_action/flee/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/list/resolved = resolve_named_target(borg, input, "threat", "Say what to flee from.")
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/turf/refuge = find_refuge(borg, resolved[1])
	if(!refuge)
		return error("There is no reachable tile far enough from [resolved[2]] to run to. Try cyborg_move_to a known area, cyborg_door_control to open a way out, or fight with cyborg_engage if your laws allow it.")
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_FLEE, refuge, "Fleeing from [resolved[2]]", "You got away from [resolved[2]].", AI_API_BORG_FLEE_TIMEOUT))
		return error("You cannot run away now: no task could be started. Try cyborg_move_to somewhere safe.")
	return success("Running from [resolved[2]] to [describe_location(refuge)].")

/// Returns a standable reachable tile far from the threat, out of its view if there is one, or null.
/datum/ai_api_tool/borg_action/flee/proc/find_refuge(mob/living/silicon/robot/borg, atom/threat)
	var/turf/threat_turf = get_turf(threat)
	var/list/watched = list()
	for(var/turf/seen in view(AI_API_BORG_VIEW_RANGE, threat_turf))
		watched[seen] = TRUE
	var/list/hidden = list()
	var/list/exposed = list()
	for(var/turf/open/candidate in RANGE_TURFS(AI_API_BORG_FLEE_SEARCH_RANGE, borg))
		if(isspaceturf(candidate) || candidate.is_blocked_turf() || !candidate.can_cross_safely(borg))
			continue
		if(get_dist(candidate, threat_turf) < AI_API_BORG_FLEE_DISTANCE)
			continue
		if(watched[candidate])
			exposed += candidate
		else
			hidden += candidate
	return first_reachable(borg, hidden) || first_reachable(borg, exposed)

/// Returns the nearest of the turfs that has a path from the cyborg, checking only a few, or null. Sleeps while it paths.
/datum/ai_api_tool/borg_action/flee/proc/first_reachable(mob/living/silicon/robot/borg, list/turfs)
	for(var/check in 1 to AI_API_BORG_FLEE_MAX_PATH_CHECKS)
		var/turf/nearest
		for(var/turf/candidate as anything in turfs)
			if(!nearest || get_dist(borg, candidate) < get_dist(borg, nearest))
				nearest = candidate
		if(!nearest)
			return null
		turfs -= nearest
		if(length(get_path_to(borg, nearest, AI_API_BORG_FLEE_PATH_LENGTH, 0, ai_api_cyborg_access(borg))))
			return nearest
	return null
