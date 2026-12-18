/**
 * Walks the cyborg somewhere. The destination is, in this order:
 * - "ai_eye": the tile under the eye of the AI the cyborg is connected to
 * - the name of something the cyborg can see: it walks up beside it
 * - the name of an area: it walks to the open tile of that area nearest to it, and gives up if there is no way
 */
/datum/ai_api_tool/borg_action/move_to
	name = "cyborg_move_to"
	description = "Walk somewhere over time. Destination: the name of something you can see, an area name (you go to its nearest open tile), or \"" + AI_API_BORG_DEST_AI_EYE + "\" for where your AI's eye is. Returns at once; you are told when you arrive or fail."

/datum/ai_api_tool/borg_action/move_to/build_input_schema()
	return make_schema(list("destination" = text_property("Name of a visible thing, an area name, or \"[AI_API_BORG_DEST_AI_EYE]\".", AI_API_BORG_MAX_QUERY_LENGTH)), list("destination"))

/datum/ai_api_tool/borg_action/move_to/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_borg(brain)
	if(!borg)
		return error("You have no cyborg body.")
	var/problem = ai_api_cyborg_get_problem(borg)
	if(problem)
		return error(problem)
	var/destination = get_text_arg(input, "destination", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!destination)
		return error("Say where to go.")
	var/list/resolved = resolve_destination(borg, destination)
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/atom/target = resolved[1]
	var/label = resolved[2]
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller.start_task(AI_API_BORG_TASK_MOVE, target, "Moving to [label]", "Arrived at [label].", AI_API_BORG_MOVE_TIMEOUT))
		return error("You cannot go there.")
	return success("Moving to [label], [get_dist(borg, target)] tiles away.")

/// Returns list(target atom, label) for the destination text, or an error result. Check with istype(, /datum/ai_api_tool_result).
/datum/ai_api_tool/borg_action/move_to/proc/resolve_destination(mob/living/silicon/robot/borg, destination)
	if(lowertext(destination) == AI_API_BORG_DEST_AI_EYE)
		return resolve_ai_eye(borg)
	var/list/visible = get_visible(borg)
	var/list/matches = find_matches(assoc_to_keys(visible), destination)
	if(length(matches) > 1)
		return error("\"[destination]\" matches several things you see: [describe_candidates(matches)]. Use a longer name.")
	if(length(matches))
		return list(visible[matches[1]], matches[1])
	return resolve_area(borg, destination)

/// Returns list(turf, label) for the tile under the connected AI's eye, or an error result.
/datum/ai_api_tool/borg_action/move_to/proc/resolve_ai_eye(mob/living/silicon/robot/borg)
	var/mob/living/silicon/ai/ai = borg.connected_ai
	if(QDELETED(ai) || QDELETED(ai.eyeobj))
		return error("You are not connected to an AI with a camera eye.")
	var/turf/eye_turf = get_turf(ai.eyeobj)
	if(!eye_turf || eye_turf.z != borg.z)
		return error("Your AI's eye is not on your level.")
	var/turf/standable = find_standable_turf(borg, RANGE_TURFS(AI_API_BORG_EYE_SEARCH_RANGE, eye_turf), eye_turf)
	if(!standable)
		return error("There is no open tile near your AI's eye.")
	return list(standable, "your AI's eye")

/// Returns list(turf, label) for the open tile of the named area nearest to the cyborg, or an error result.
/datum/ai_api_tool/borg_action/move_to/proc/resolve_area(mob/living/silicon/robot/borg, destination)
	var/list/areas_by_name = list()
	for(var/area/candidate as anything in GLOB.sortedAreas)
		LAZYADD(areas_by_name[strip_html_simple(candidate.name, AI_API_BORG_MAX_QUERY_LENGTH)], candidate)
	var/list/matches = find_matches(assoc_to_keys(areas_by_name), destination)
	if(!length(matches))
		return error("\"[destination]\" is not \"[AI_API_BORG_DEST_AI_EYE]\", anything you can see, or an area name.")
	if(length(matches) > 1)
		return error("\"[destination]\" matches several areas: [describe_candidates(matches)]. Use the full name.")
	var/list/candidate_turfs = list()
	for(var/area/chosen as anything in areas_by_name[matches[1]])
		for(var/turf/open/area_turf in chosen)
			if(area_turf.z == borg.z)
				candidate_turfs += area_turf
	var/turf/standable = find_standable_turf(borg, candidate_turfs, get_turf(borg))
	if(!standable)
		return error("No open tile of [matches[1]] on your level.")
	return list(standable, matches[1])

/// Returns the turf of the list nearest to the origin that a cyborg can stand on, or null.
/datum/ai_api_tool/borg_action/move_to/proc/find_standable_turf(mob/living/silicon/robot/borg, list/turfs, turf/origin)
	var/turf/best
	var/best_distance
	for(var/turf/candidate as anything in turfs)
		if(!isopenturf(candidate) || isspaceturf(candidate) || candidate.is_blocked_turf() || !candidate.can_cross_safely(borg))
			continue
		var/distance = get_dist(origin, candidate)
		if(isnull(best_distance) || distance < best_distance)
			best = candidate
			best_distance = distance
	return best
