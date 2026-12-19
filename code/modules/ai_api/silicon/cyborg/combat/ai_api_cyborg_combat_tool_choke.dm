/**
 * Lists one-tile-wide corridors near the cyborg, where a melee or stun cyborg meets enemies one at a time.
 */
/datum/ai_api_tool/borg_action/choke_points
	name = "cyborg_choke_points"
	description = "List up to 5 reachable one-tile corridor tiles nearby, away from a threat if given, to fight or stun enemies one at a time."

/datum/ai_api_tool/borg_action/choke_points/build_input_schema()
	return make_schema(list("threat" = text_property("#handle, visible name or \"x,y\" of the threat to retreat from.", AI_API_BORG_MAX_QUERY_LENGTH)))

/datum/ai_api_tool/borg_action/choke_points/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/turf/threat_turf
	var/threat_label = "no threat given"
	if(get_text_arg(input, "threat", AI_API_BORG_MAX_QUERY_LENGTH))
		var/list/resolved = resolve_combat_target(borg, input, "threat", "Say what to retreat from.")
		if(istype(resolved, /datum/ai_api_tool_result))
			return resolved
		threat_turf = resolved[1]
		threat_label = "threat [resolved[2]] at [ai_api_coord_text(threat_turf)]"
	var/list/points = find_points(borg, threat_turf)
	if(!length(points))
		return error("No one-tile-wide corridor within [AI_API_BORG_CHOKE_RADIUS] tiles of you has a path from you. Fight where you stand, move toward maintenance or a doorway with cyborg_move_to, or use cyborg_flee.")
	var/list/lines = list("Choke points ([threat_label]). Walk there with cyborg_move_to \"x,y\"; stand in it so only one enemy reaches you at a time.")
	for(var/turf/point as anything in points)
		lines += describe_point(borg, point, threat_turf)
	return success(jointext(lines, "\n"))

/// Returns the choke tiles the cyborg can walk to, those farther from the threat than the cyborg first, then nearest first.
/datum/ai_api_tool/borg_action/choke_points/proc/find_points(mob/living/silicon/robot/borg, turf/threat_turf)
	var/list/candidates = list()
	var/turf/here = get_turf(borg)
	for(var/turf/open/spot in RANGE_TURFS(AI_API_BORG_CHOKE_RADIUS, here))
		if(isspaceturf(spot) || ai_api_cyborg_tile_hazard(borg, spot) || !ai_api_cyborg_combat_choke_kind(spot))
			continue
		if(spot != here && locate(/mob/living) in spot)
			continue
		candidates += spot
	var/list/found = list()
	var/path_checks = 0
	while(length(candidates) && length(found) < AI_API_BORG_COMBAT_MAX_RESULTS && path_checks < AI_API_BORG_COMBAT_PATH_CHECKS)
		var/turf/best = candidates[1]
		for(var/turf/candidate as anything in candidates)
			if(rank(borg, candidate, threat_turf) < rank(borg, best, threat_turf))
				best = candidate
		candidates -= best
		path_checks++
		if(best == here || length(get_path_to(borg, best, AI_API_BORG_COMBAT_PATH_LENGTH, 0, ai_api_cyborg_access(borg))))
			found += best
	return found

/// Returns a number that is lower for better choke tiles: away from the threat, then near the cyborg.
/datum/ai_api_tool/borg_action/choke_points/proc/rank(mob/living/silicon/robot/borg, turf/spot, turf/threat_turf)
	var/toward_threat = threat_turf && get_dist(spot, threat_turf) < get_dist(borg, threat_turf)
	return (toward_threat ? 1000 : 0) + get_dist(borg, spot)

/// Returns the line about one choke tile.
/datum/ai_api_tool/borg_action/choke_points/proc/describe_point(mob/living/silicon/robot/borg, turf/point, turf/threat_turf)
	var/area_name = strip_html_simple(get_area_name(point, TRUE), AI_API_BORG_MAX_QUERY_LENGTH)
	var/threat_text = threat_turf ? ", [get_dist(point, threat_turf)] from the threat" : ""
	return "[ai_api_coord_text(point)] [area_name], [ai_api_cyborg_combat_choke_kind(point)], [get_dist(borg, point)] from you[threat_text]"
