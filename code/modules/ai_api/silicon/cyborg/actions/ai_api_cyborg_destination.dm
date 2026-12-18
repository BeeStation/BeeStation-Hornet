/**
 * Turns a destination the model names into a place the cyborg can walk to. Shared by the move and route tools.
 *
 * In this order the destination is "ai_eye" (the tile under the eye of the connected AI), the name of something
 * the cyborg can see (it walks up beside it), or an area name (the open tile of that area nearest to it).
 */

/// Returns list(target atom, label) for the destination text, or an error result. Check with istype(, /datum/ai_api_tool_result).
/datum/ai_api_tool/borg_action/proc/resolve_destination(mob/living/silicon/robot/borg, destination)
	if(lowertext(destination) == AI_API_BORG_DEST_AI_EYE)
		return resolve_ai_eye(borg)
	var/list/visible = get_visible(borg)
	var/list/matches = find_matches(assoc_to_keys(visible), destination)
	if(length(matches) > 1)
		return error("\"[strip_html_simple(destination, AI_API_BORG_MAX_QUERY_LENGTH)]\" matches several things you see: [describe_candidates(matches)]. Repeat it with a longer, exact name.")
	if(length(matches))
		return list(visible[matches[1]], matches[1])
	return resolve_area(borg, destination)

/// Returns list(turf, label) for the tile under the connected AI's eye, or an error result.
/datum/ai_api_tool/borg_action/proc/resolve_ai_eye(mob/living/silicon/robot/borg)
	var/mob/living/silicon/ai/ai = borg.connected_ai
	if(QDELETED(ai) || QDELETED(ai.eyeobj))
		return error("You are not connected to an AI with a camera eye, so \"[AI_API_BORG_DEST_AI_EYE]\" does not work. Name something you can see or an area instead.")
	var/turf/eye_turf = get_turf(ai.eyeobj)
	if(!eye_turf || eye_turf.z != borg.z)
		return error("Your AI's eye is not on your level. Ask your AI on AI Private to move it near you, or name something you can see or an area.")
	var/turf/standable = find_standable_turf(borg, RANGE_TURFS(AI_API_BORG_EYE_SEARCH_RANGE, eye_turf), eye_turf)
	if(!standable)
		return error("There is no open tile near your AI's eye. Ask your AI on AI Private to move the eye to a floor, or name an area instead.")
	return list(standable, "your AI's eye")

/// Returns list(turf, label) for the open tile of the named area nearest to the cyborg, or an error result.
/datum/ai_api_tool/borg_action/proc/resolve_area(mob/living/silicon/robot/borg, destination)
	var/list/areas_by_name = list()
	for(var/area/candidate as anything in GLOB.sortedAreas)
		LAZYADD(areas_by_name[strip_html_simple(candidate.name, AI_API_BORG_MAX_QUERY_LENGTH)], candidate)
	var/list/matches = find_matches(assoc_to_keys(areas_by_name), destination)
	if(!length(matches))
		return error("\"[strip_html_simple(destination, AI_API_BORG_MAX_QUERY_LENGTH)]\" is not \"[AI_API_BORG_DEST_AI_EYE]\", anything you can see, or an area name. [describe_suggestions(assoc_to_keys(get_visible(borg)), "")] Area names look like \"Medbay\" or \"Bridge\".")
	if(length(matches) > 1)
		return error("\"[strip_html_simple(destination, AI_API_BORG_MAX_QUERY_LENGTH)]\" matches several areas: [describe_candidates(matches)]. Repeat it with the full area name.")
	var/list/candidate_turfs = list()
	for(var/area/chosen as anything in areas_by_name[matches[1]])
		for(var/turf/open/area_turf in chosen)
			if(area_turf.z == borg.z)
				candidate_turfs += area_turf
	var/turf/standable = find_standable_turf(borg, candidate_turfs, get_turf(borg))
	if(!standable)
		return error("No open tile of [matches[1]] on your level, or it is blocked. Try another area, or open the way with cyborg_door_control.")
	return list(standable, matches[1])

/// Returns the turf of the list nearest to the origin that a cyborg can stand on, or null.
/datum/ai_api_tool/borg_action/proc/find_standable_turf(mob/living/silicon/robot/borg, list/turfs, turf/origin)
	var/turf/best
	var/best_distance
	for(var/turf/candidate as anything in turfs)
		if(!ai_api_cyborg_can_stand_on(borg, candidate))
			continue
		var/distance = get_dist(origin, candidate)
		if(isnull(best_distance) || distance < best_distance)
			best = candidate
			best_distance = distance
	return best

/// Returns TRUE if the cyborg could stand on the turf: open, not space, nothing solid on it, nothing harmful.
/proc/ai_api_cyborg_can_stand_on(mob/living/silicon/robot/borg, turf/candidate)
	return isopenturf(candidate) && !isspaceturf(candidate) && !candidate.is_blocked_turf() && candidate.can_cross_safely(borg)
