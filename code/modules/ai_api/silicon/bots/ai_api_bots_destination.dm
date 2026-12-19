/**
 * Works out where a summoned bot should go.
 *
 * The destination is the camera eye's turf, something visible in the eye's view, or an area.
 * Every answer is an open turf the AI can see, the same test as the waypoint click.
 */
/datum/ai_api_tool/awareness/bots/bot_command

/// Returns a turf for the destination text, or an error result. Check with istype(, /datum/ai_api_tool_result).
/datum/ai_api_tool/awareness/bots/bot_command/proc/resolve_destination(mob/living/silicon/ai/ai, destination)
	var/problem = get_problem(ai)
	if(problem)
		return error(problem)
	if(LOWER_TEXT(destination) == AI_API_BOT_DEST_CAMERA)
		return check_waypoint(ai, get_turf(ai.eyeobj), "Your eye's tile")
	var/datum/ai_api_scan/scan = new
	scan.scan(ai)
	if(!scan.center)
		return error("You have no view to pick a destination from. Move your eye with camera_goto first.")
	var/list/labelled = scan.label(scan.mobs + scan.objects)
	var/list/matches = find_matches(assoc_to_keys(labelled), destination)
	if(length(matches) > 1)
		return error("\"[destination]\" matches several things in view: [describe_candidates(matches)]. Use a longer name.")
	if(length(matches))
		var/atom/thing = labelled[matches[1]]
		return check_waypoint(ai, get_turf(thing), matches[1])
	return resolve_area(ai, scan.center, destination)

/// Returns the open visible turf of the named area nearest the eye, or an error result.
/datum/ai_api_tool/awareness/bots/bot_command/proc/resolve_area(mob/living/silicon/ai/ai, turf/center, destination)
	var/list/areas_by_name = list()
	for(var/area/candidate as anything in get_sorted_areas())
		areas_by_name[candidate.name] = candidate
	var/list/matches = find_matches(assoc_to_keys(areas_by_name), destination)
	if(!length(matches))
		return error("\"[destination]\" is not \"[AI_API_BOT_DEST_CAMERA]\", anything in view or an area. Look first, or move your eye there.")
	if(length(matches) > 1)
		return error("\"[destination]\" matches several areas: [describe_candidates(matches)]. Use the full name.")
	var/area/chosen = areas_by_name[matches[1]]
	var/turf/best
	var/best_distance
	for(var/turf/open/candidate in chosen.get_turfs_by_zlevel(center.z)) // Areas keep turfs in lists by level, not in contents.
		if(!is_valid_waypoint(ai, candidate))
			continue
		var/distance = get_dist(center, candidate)
		if(isnull(best_distance) || distance < best_distance)
			best = candidate
			best_distance = distance
	if(!best)
		return error("No open tile of [matches[1]] is visible to you. Move your eye there with camera_goto first.")
	return best

/// Returns the turf if a bot can be sent to it, or an error result saying why not.
/datum/ai_api_tool/awareness/bots/bot_command/proc/check_waypoint(mob/living/silicon/ai/ai, turf/target, label)
	if(!is_valid_waypoint(ai, target))
		return error("[label] is not a visible open tile with nothing in the way. Pick an open floor tile on camera, or move your eye there with camera_goto.")
	return target

/// Returns whether the turf is open, unobstructed, and passes the player's waypoint test: near the core or on camera.
/datum/ai_api_tool/awareness/bots/bot_command/proc/is_valid_waypoint(mob/living/silicon/ai/ai, turf/target)
	if(!isopenturf(target) || target.is_blocked_turf())
		return FALSE
	return (target in range(get_turf(ai))) || GLOB.cameranet.checkTurfVis(target)
