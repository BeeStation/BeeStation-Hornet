/**
 * Lists tiles a cyborg can shoot a target from without being walked up to. Lasers fly through windows and grilles, a
 * creature does not walk through them, so a tile behind glass is the best.
 */
/datum/ai_api_tool/borg_action/firing_spots
	name = "cyborg_firing_spots"
	description = "List up to 5 reachable tiles with a clear laser line to a target, best first: behind glass (lasers pass windows, it cannot walk to you) before open ground."

/datum/ai_api_tool/borg_action/firing_spots/build_input_schema()
	return make_schema(list("target" = text_property("A #handle, a visible name or \"x,y\" of who to shoot.", AI_API_BORG_MAX_QUERY_LENGTH)), list("target"))

/datum/ai_api_tool/borg_action/firing_spots/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/list/resolved = resolve_combat_target(borg, input, "target", "Say who to find a firing spot against.")
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/turf/target_turf = resolved[1]
	var/mob/mover = get_route_mover(borg, resolved[3])
	var/list/spots = find_spots(borg, target_turf, mover)
	if(!length(spots))
		return error("No tile within [AI_API_BORG_COMBAT_SPOT_RADIUS] tiles of you has a clear laser line to [resolved[2]] and a path from you. Move closer with cyborg_move_to, or fight up close with cyborg_engage if your laws allow it.")
	var/list/lines = list("Firing spots against [resolved[2]] at [ai_api_coord_text(target_turf)]. Walk there with cyborg_move_to \"x,y\", then cyborg_fire_at.")
	for(var/list/spot as anything in spots)
		lines += describe_spot(spot, target_turf)
	return success(jointext(lines, "\n"))

/// Returns the spots as list(turf, line result, walk steps of the target or null), best first, each checked for a path from the cyborg.
/datum/ai_api_tool/borg_action/firing_spots/proc/find_spots(mob/living/silicon/robot/borg, turf/target_turf, atom/movable/mover)
	var/list/candidates = gather_candidates(borg, target_turf, mover)
	var/list/found = list()
	var/path_checks = 0
	while(length(candidates) && length(found) < AI_API_BORG_COMBAT_MAX_RESULTS && path_checks < AI_API_BORG_COMBAT_PATH_CHECKS)
		var/list/best = candidates[1]
		for(var/list/candidate as anything in candidates)
			if(rank(borg, candidate) < rank(borg, best))
				best = candidate
		candidates -= list(best)
		path_checks++
		if(best[1] == get_turf(borg) || length(get_path_to(borg, best[1], AI_API_BORG_COMBAT_PATH_LENGTH, 0, ai_api_cyborg_access(borg))))
			found += list(best)
	return found

/// Returns list(turf, line result, walk steps or null) for each tile with a clear laser line to the target, capped.
/datum/ai_api_tool/borg_action/firing_spots/proc/gather_candidates(mob/living/silicon/robot/borg, turf/target_turf, atom/movable/mover)
	var/list/candidates = list()
	var/turf/here = get_turf(borg)
	for(var/turf/open/spot in RANGE_TURFS(AI_API_BORG_COMBAT_SPOT_RADIUS, here))
		if(length(candidates) >= AI_API_BORG_COMBAT_MAX_CANDIDATES)
			break
		var/range = get_dist(spot, target_turf)
		if(range < AI_API_BORG_COMBAT_MIN_FIRE_RANGE || range > AI_API_BORG_COMBAT_MAX_FIRE_RANGE)
			continue
		if(spot != here && !ai_api_cyborg_can_stand_on(borg, spot))
			continue
		var/line = ai_api_cyborg_combat_fire_line(spot, target_turf)
		if(line == AI_API_FIRE_LINE_BLOCKED)
			continue
		candidates += list(list(spot, line, ai_api_cyborg_combat_walk_steps(target_turf, spot, mover)))
	return candidates

/// Returns a number that is lower for better spots: behind glass first, then no walk for the target, then nearer to the cyborg.
/datum/ai_api_tool/borg_action/firing_spots/proc/rank(mob/living/silicon/robot/borg, list/candidate)
	var/glass_rank = candidate[2] == AI_API_FIRE_LINE_GLASS ? 0 : 2
	var/walk_rank = isnull(candidate[3]) ? 0 : 1
	return (glass_rank + walk_rank) * 1000 + get_dist(borg, candidate[1])

/// Returns the line about one spot.
/datum/ai_api_tool/borg_action/firing_spots/proc/describe_spot(list/spot, turf/target_turf)
	var/turf/place = spot[1]
	var/cover = spot[2] == AI_API_FIRE_LINE_GLASS ? "behind glass" : "open"
	var/walk = isnull(spot[3]) ? "it has no short walk to you" : "it can walk to you in [spot[3]] steps"
	return "[ai_api_coord_text(place)] [cover], [get_dist(place, target_turf)] tiles from it, [walk]"
