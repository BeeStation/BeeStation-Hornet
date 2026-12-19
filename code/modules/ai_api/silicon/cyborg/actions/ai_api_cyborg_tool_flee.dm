/// Runs away from a danger to the nearest reachable tile far enough from it, crossing fire if that is the only way out.
/datum/ai_api_tool/borg_action/flee
	name = "cyborg_flee"
	description = "Run from a danger (\"supermatter\", \"x,y\", visible thing or area name) to the nearest safe tile far from it, even through fire. Returns at once."

/datum/ai_api_tool/borg_action/flee/build_input_schema()
	return make_schema(list(
		"from" = text_property("\"supermatter\", \"x,y\", handle, visible thing or area name to flee.", AI_API_BORG_MAX_QUERY_LENGTH),
		"distance" = number_property("Tiles away to get, default [AI_API_BORG_ESCAPE_DISTANCE].", AI_API_BORG_ESCAPE_MIN_DISTANCE, AI_API_BORG_ESCAPE_MAX_DISTANCE),
	), list("from"))

/datum/ai_api_tool/borg_action/flee/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/query = get_text_arg(input, "from", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "from", AI_API_BORG_MAX_QUERY_LENGTH)] Say what to flee from: \"[AI_API_BORG_DEST_SUPERMATTER]\", coordinates such as \"112,98\", a handle, a visible thing or an area name.")
	var/list/danger = resolve_danger(borg, query)
	if(istype(danger, /datum/ai_api_tool_result))
		return danger
	var/distance = get_number_arg(input, "distance", AI_API_BORG_ESCAPE_MIN_DISTANCE, AI_API_BORG_ESCAPE_MAX_DISTANCE) || AI_API_BORG_ESCAPE_DISTANCE
	ai_api_cyborg_cancel_plans(borg) // A new order replaces the old route search.
	var/queued = ai_api_cyborg_escape_then(borg, danger[1], danger[2], distance, CALLBACK(src, PROC_REF(start_flee), borg, danger[3], distance))
	if(istext(queued))
		return error(queued)
	return success("Escape search queued: you start running from [danger[3]] when it finishes, and you are told if there is no way out.")

/// Starts the run once the escape is planned. Returns what the cyborg is told: the run begun, or why there is no way out.
/datum/ai_api_tool/borg_action/flee/proc/start_flee(mob/living/silicon/robot/borg, label, distance, datum/ai_api_cyborg_route/plan)
	if(plan.refusal)
		return "Cannot flee from [label]. [plan.refusal]"
	var/turf/refuge = length(plan.path) ? plan.path[length(plan.path)] : null
	if(!refuge)
		return "You are already at least [distance] tiles from [label]. Stay out of its way, or pick a further distance."
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_FLEE, refuge, "Fleeing from [label]", "You got away from [label].", ai_api_cyborg_move_timeout(borg, length(plan.path))))
		return "You cannot run from [label]: no task could be started. Try cyborg_move_to somewhere safe."
	controller.set_route_plan(plan)
	return "Running from [label] to [ai_api_cyborg_coordinate_text(refuge)]: [length(plan.path)] steps, about [ai_api_cyborg_travel_seconds(borg, length(plan.path))]s, opening [length(plan.legs)] door\s on the way.[plan.describe_crossings()] You are told when you arrive or fail."

/// Returns list(the danger's tile, the areas it counts as, its label) for what to flee from, or an error result. An area name means the whole area: the cyborg gets out of it, not to its nearest tile.
/datum/ai_api_tool/borg_action/flee/proc/resolve_danger(mob/living/silicon/robot/borg, query)
	if(LOWER_TEXT(query) == AI_API_BORG_DEST_SUPERMATTER)
		return resolve_supermatter(borg)
	var/list/parsed = ai_api_cyborg_parse_coordinates(query)
	if(parsed)
		return resolve_danger_coordinates(borg, parsed)
	var/list/found = resolve_visible(borg, query)
	if(!istype(found, /datum/ai_api_tool_result))
		return describe_danger(borg, get_turf(found[1]), found[2])
	var/list/area_matches = ai_api_cyborg_match_areas(ai_api_cyborg_area_entries(borg), query)
	if(!length(area_matches))
		return found // Nothing visible and no such area: say what is visible.
	var/datum/ai_api_cyborg_area_entry/entry = area_matches[1]
	var/turf/center = entry.get_center_turf(borg.z)
	if(!center)
		return error("Cannot tell where [entry.name] is. Give coordinates such as \"112,98\" instead.")
	return list(center, entry.areas.Copy(), "[entry.name] [ai_api_cyborg_coordinate_text(center)]")

/// Returns the danger list for the main supermatter, or an error result if the station has none.
/datum/ai_api_tool/borg_action/flee/proc/resolve_supermatter(mob/living/silicon/robot/borg)
	var/turf/engine = get_turf(GLOB.main_supermatter_engine)
	if(!engine)
		return error("The station has no supermatter to flee from. Give coordinates such as \"112,98\", a handle or a visible thing instead.")
	if(engine.z != borg.z)
		return error("The supermatter is not on your level, so you are not in its way. Stay where you are, or give coordinates of the danger you mean.")
	return describe_danger(borg, engine, "the supermatter")

/// Returns the danger list for a coordinate pair, or an error result if there is no such tile.
/datum/ai_api_tool/borg_action/flee/proc/resolve_danger_coordinates(mob/living/silicon/robot/borg, list/parsed)
	var/list/clamped = ai_api_cyborg_clamp_coordinates(parsed)
	var/turf/place = locate(clamped[1], clamped[2], borg.z)
	if(!place)
		return error("There is no tile at ([clamped[1]],[clamped[2]]) on your level. Coordinates run from (1,1) to ([world.maxx],[world.maxy]).")
	return describe_danger(borg, place, "the danger")

/// Returns list(tile, list(its area), label with coordinates), or an error result if the tile is on another level.
/datum/ai_api_tool/borg_action/flee/proc/describe_danger(mob/living/silicon/robot/borg, turf/place, label)
	if(!place || place.z != borg.z)
		return error("[label] is not on your level, so you cannot flee from it. Pick something on your own level.")
	return list(place, list(get_area(place)), "[label] [ai_api_cyborg_coordinate_text(place)]")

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
