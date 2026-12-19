/**
 * Shows the AI how one of its cyborgs would walk to a place, so it can clear the way and give exact coordinates.
 *
 * Read-only: it plans a path in the work subsystem and changes nothing. The route arrives as an event when it is planned.
 */
/datum/ai_api_tool/awareness/cyborg_route_check
	name = "cyborg_route_check"
	description = "Check a cyborg's walk to a destination without moving it: steps, waypoints, every door or firelock with (x,y), state, whether door_control can open it."

/datum/ai_api_tool/awareness/cyborg_route_check/build_input_schema()
	return make_schema(list(
		"cyborg" = text_property("Cyborg name from cyborg_list.", AI_API_COORD_MAX_QUERY_LENGTH),
		"destination" = text_property("\"x,y\", area name or name of a thing in view.", AI_API_COORD_MAX_QUERY_LENGTH),
	), list("cyborg", "destination"))

/datum/ai_api_tool/awareness/cyborg_route_check/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error(missing_body_text)
	var/problem = get_problem(ai, FALSE)
	if(problem)
		return error(problem)
	var/cyborg_query = get_text_arg(input, "cyborg", AI_API_COORD_MAX_QUERY_LENGTH)
	var/destination_query = get_text_arg(input, "destination", AI_API_COORD_MAX_QUERY_LENGTH)
	if(!cyborg_query || !destination_query)
		return error("Both \"cyborg\" (a name from cyborg_list) and \"destination\" (\"x,y\", an area name or a visible thing) are required.")
	var/mob/living/silicon/robot/borg = find_cyborg(ai, cyborg_query)
	if(istext(borg))
		return error(borg)
	var/list/resolved = resolve_destination(ai, borg, destination_query)
	if(istext(resolved))
		return error(resolved)
	var/turf/goal = resolved[1]
	var/header = "[strip_html_simple(borg.real_name, AI_API_COORD_MAX_QUERY_LENGTH)] [ai_api_coord_text(borg)] to [resolved[2]]"
	if(get_turf(borg) == goal)
		return success("[header]: already there.")
	var/job = ai_api_cyborg_queue_plan(borg, goal, CALLBACK(src, PROC_REF(deliver_route), ai, borg, header))
	if(istext(job))
		return error("[header]: [job]")
	return success("[header]: route search queued. The route arrives as a task event when it is planned.")

/// Tells the AI the planned route, or why there is none.
/datum/ai_api_tool/awareness/cyborg_route_check/proc/deliver_route(mob/living/silicon/ai/ai, mob/living/silicon/robot/borg, header, datum/ai_api_work/cyborg_route/job)
	if(QDELETED(ai) || QDELETED(borg) || !ai.ai_api_brain)
		return
	var/datum/ai_api_cyborg_route/plan = job.result
	if(job.error_text || !plan)
		ai.ai_api_brain.queue_event(AI_API_EVENT_TOOL_DONE, "[header]: the route search failed. Try cyborg_route_check again.")
		return
	ai.ai_api_brain.queue_event(AI_API_EVENT_TOOL_DONE, describe_route(ai, borg, header, plan))

/// Returns the connected cyborg called query, or error text.
/datum/ai_api_tool/awareness/cyborg_route_check/proc/find_cyborg(mob/living/silicon/ai/ai, query)
	var/list/by_name = list()
	for(var/mob/living/silicon/robot/cyborg as anything in ai.connected_robots)
		by_name[strip_html_simple(cyborg.real_name, AI_API_COORD_MAX_QUERY_LENGTH)] = cyborg
	var/list/matches = find_matches(assoc_to_keys(by_name), query)
	if(!length(matches))
		return "None of your cyborgs is called \"[query]\". Yours: [length(by_name) ? describe_candidates(assoc_to_keys(by_name)) : "none"]. Call cyborg_list."
	if(length(matches) > 1)
		return "\"[query]\" matches several cyborgs: [describe_candidates(matches)]. Use a longer name."
	return by_name[matches[1]]

/// Returns list(turf, label) for the destination, or error text. Tries coordinates, then areas, then things the eye sees.
/datum/ai_api_tool/awareness/cyborg_route_check/proc/resolve_destination(mob/living/silicon/ai/ai, mob/living/silicon/robot/borg, query)
	var/turf/spot = ai_api_parse_coords(query, borg.z)
	if(spot)
		return list(spot, ai_api_coord_text(spot))
	var/turf/in_area = ai_api_area_turf(query, get_turf(borg))
	if(in_area)
		return list(in_area, "[strip_html_simple(get_area_name(in_area, TRUE), AI_API_COORD_MAX_QUERY_LENGTH)] [ai_api_coord_text(in_area)]")
	var/datum/ai_api_scan/scan = ai.ai_api_new_scan()
	var/list/labelled = scan.label(scan.collect_all(ai, AI_API_AWARE_SEARCH_MAX_RANGE))
	var/list/matches = find_matches(assoc_to_keys(labelled), query)
	if(length(matches) == 1)
		var/atom/thing = labelled[matches[1]]
		return list(get_turf(thing), "[matches[1]] [ai_api_coord_text(thing)]")
	if(length(matches) > 1)
		return "\"[query]\" matches several visible things: [describe_candidates(matches)]. Use a longer name or give coordinates \"x,y\"."
	return "\"[query]\" is not coordinates, an area on the cyborg's level or a visible thing. Give \"x,y\" (for example from search_view), an area name from camera_list, or a name your eye can see."

/// Returns the route text: the path, or if the cyborg cannot reach the goal, where it would get to and what blocks it. It is the plan the cyborg's own move follows.
/datum/ai_api_tool/awareness/cyborg_route_check/proc/describe_route(mob/living/silicon/ai/ai, mob/living/silicon/robot/borg, header, datum/ai_api_cyborg_route/plan)
	if(plan.refusal)
		return "[header]: [plan.refusal]"
	var/list/path = plan.path
	var/list/lines = list()
	if(plan.partial_to)
		lines += "[header]: [plan.tube_from ? plan.describe_tube() : ""][plan.describe_partial(TRUE)]"
		lines += "The walk is [length(path)] steps. Via [describe_waypoints(path)].[plan.describe_crossings()]"
	else
		lines += "[header]: [length(path)] steps. [plan.tube_from ? plan.describe_tube() : ""]Via [describe_waypoints(path)].[plan.describe_crossings()]"
	lines += ai_api_route_door_lines(ai, borg, path)
	return lines.Join("\n")

/// Returns the waypoints of a path as "(x,y) (x,y) ...", ending with the last tile.
/datum/ai_api_tool/awareness/cyborg_route_check/proc/describe_waypoints(list/path)
	var/list/points = list()
	for(var/i in 1 to length(path))
		if(i % AI_API_COORD_WAYPOINT_STEP && i != length(path))
			continue
		if(length(points) >= AI_API_COORD_MAX_WAYPOINTS - 1 && i != length(path))
			continue
		points += ai_api_coord_text(path[i])
	return points.Join(" ")
