/**
 * Turns a destination the model names into a place the cyborg can walk to. Shared by the move, route and drag tools.
 *
 * In this order the destination is "ai_eye" (the tile under the eye of the connected AI), coordinates ("x,y" on the
 * cyborg's level), a name that is exactly the name of something the cyborg can see (it walks up beside it), an area
 * name (the open tile of that area nearest to it; one that is exact or starts with the query outranks things whose
 * names merely start with it), then any other name of something it can see. Every label carries coordinates so the model and the AI can refer to the place.
 */

/// Returns list(target atom, label) for the destination text, or an error result. Check with istype(, /datum/ai_api_tool_result).
/datum/ai_api_tool/borg_action/proc/resolve_destination(mob/living/silicon/robot/borg, destination)
	if(LOWER_TEXT(destination) == AI_API_BORG_DEST_AI_EYE)
		return resolve_ai_eye(borg)
	var/list/parsed = ai_api_cyborg_parse_coordinates(destination)
	if(parsed)
		return resolve_coordinates(borg, parsed)
	var/list/visible = get_visible(borg)
	var/handled = lookup_handle(borg, destination)
	if(!isnull(handled))
		return resolve_handled_destination(borg, handled, visible)
	var/list/matches = find_matches(assoc_to_keys(without_own_tile(borg, visible)), destination)
	var/list/entries = ai_api_cyborg_area_entries(borg)
	var/list/area_matches = ai_api_cyborg_match_areas(entries, destination)
	var/datum/ai_api_cyborg_area_entry/best_area = length(area_matches) ? area_matches[1] : null
	if(best_area && !is_exact_name(matches, destination) && ai_api_area_name_is_close(best_area.name, destination))
		return resolve_area_entry(borg, best_area) // The name of an area outranks things whose names merely start with it.
	if(length(matches) > 1)
		return error("No single match: \"[strip_html_simple(destination, AI_API_BORG_MAX_QUERY_LENGTH)]\" matches several things you see: [describe_candidates(matches)]. Repeat it with a longer, exact name, or give coordinates like \"112,98\".")
	if(length(matches))
		var/atom/found = visible[matches[1]]
		return list(found, "[matches[1]] [ai_api_cyborg_coordinate_text(found)]")
	if(!best_area)
		return error(describe_no_such_name(borg, entries, destination))
	return resolve_area_entry(borg, best_area)

/// Returns TRUE if the only match is a name equal to the query, so a thing called exactly that is meant.
/datum/ai_api_tool/borg_action/proc/is_exact_name(list/matches, query)
	return length(matches) == 1 && ai_api_name_key(matches[1]) == ai_api_name_key(query)

/// Returns the visible things that are not on the cyborg's own tile. Walking "to" something under you is a walk of 0 steps that says nothing, so a name that only matches such a thing is an area name.
/datum/ai_api_tool/borg_action/proc/without_own_tile(mob/living/silicon/robot/borg, list/visible)
	var/turf/own_turf = get_turf(borg)
	var/list/elsewhere = list()
	for(var/label in visible)
		if(get_turf(visible[label]) != own_turf)
			elsewhere[label] = visible[label]
	return elsewhere

/// Returns list(thing, label) for a handle's thing in sight, else the tile it is on as coordinates would give it (a handle is a name for a place the cyborg has seen), or an error result.
/datum/ai_api_tool/borg_action/proc/resolve_handled_destination(mob/living/silicon/robot/borg, handled, list/visible)
	if(istext(handled))
		return error(handled)
	var/atom/thing = handled
	if(!istext(find_handled(thing, visible)))
		return list(thing, "[strip_html_simple(thing.name, AI_API_BORG_MAX_QUERY_LENGTH)] [ai_api_cyborg_coordinate_text(thing)]")
	var/turf/place = get_turf(thing)
	if(!place || place.z != borg.z)
		return error("[thing.name] is not on your level now, so you cannot walk to it. Search again for a fresh handle, or give coordinates.")
	return resolve_coordinates(borg, list(place.x, place.y))

/// Returns list(turf, label) for a coordinate pair on the cyborg's level: that tile, or the open tile nearest it, or an error result.
/datum/ai_api_tool/borg_action/proc/resolve_coordinates(mob/living/silicon/robot/borg, list/parsed)
	var/list/clamped = ai_api_cyborg_clamp_coordinates(parsed)
	var/turf/exact = locate(clamped[1], clamped[2], borg.z)
	if(!exact)
		return error("There is no tile at ([clamped[1]],[clamped[2]]) on your level. Coordinates run from (1,1) to ([world.maxx],[world.maxy]); use cyborg_list_areas to find places.")
	var/note = clamped[3] ? " (moved inside the map from your [parsed[1]],[parsed[2]])" : ""
	var/problem = ai_api_cyborg_tile_problem(borg, exact)
	if(!problem)
		return list(exact, "[ai_api_cyborg_coordinate_text(exact)] in [get_area_label(exact)][note]")
	var/turf/nearest = find_standable_turf(borg, RANGE_TURFS(AI_API_BORG_COORD_SEARCH_RANGE, exact), exact)
	if(nearest)
		return list(nearest, "[ai_api_cyborg_coordinate_text(nearest)] in [get_area_label(nearest)], the open tile nearest your ([clamped[1]],[clamped[2]]), which is [problem][note]")
	return error("Destination unsafe or solid: ([clamped[1]],[clamped[2]]) is [problem], and no open safe tile lies within [AI_API_BORG_COORD_SEARCH_RANGE] tiles of it. Pick a floor tile, or use a name from cyborg_list_areas.")

/// Returns the name of the area of the atom, safe to show.
/datum/ai_api_tool/borg_action/proc/get_area_label(atom/place)
	return strip_html_simple(get_area_name(place, TRUE), AI_API_BORG_MAX_QUERY_LENGTH)

/// Returns list(turf, label) for the tile under the connected AI's eye, or an error result.
/datum/ai_api_tool/borg_action/proc/resolve_ai_eye(mob/living/silicon/robot/borg)
	var/mob/living/silicon/ai/ai = borg.connected_ai
	if(QDELETED(ai) || QDELETED(ai.eyeobj))
		return error("You are not connected to an AI with a camera eye, so \"[AI_API_BORG_DEST_AI_EYE]\" does not work. Name something you can see, an area, or give coordinates like \"112,98\".")
	var/turf/eye_turf = get_turf(ai.eyeobj)
	if(!eye_turf || eye_turf.z != borg.z)
		return error("Your AI's eye is not on your level. Ask your AI on binary to move it near you, or name something you can see, an area, or coordinates.")
	var/turf/standable = find_standable_turf(borg, RANGE_TURFS(AI_API_BORG_EYE_SEARCH_RANGE, eye_turf), eye_turf)
	if(!standable)
		return error("There is no open tile near your AI's eye at [ai_api_cyborg_coordinate_text(eye_turf)]. Ask your AI on binary to move the eye to a floor, or name an area or coordinates instead.")
	return list(standable, "your AI's eye [ai_api_cyborg_coordinate_text(standable)]")

/// Returns list(turf, label) for the open tile of the area entry nearest to the cyborg, or an error result.
/datum/ai_api_tool/borg_action/proc/resolve_area_entry(mob/living/silicon/robot/borg, datum/ai_api_cyborg_area_entry/chosen)
	var/list/candidate_turfs = list()
	for(var/area/chosen_area as anything in chosen.areas)
		for(var/turf/open/area_turf in chosen_area.get_turfs_by_zlevel(borg.z)) // Areas keep turfs in lists by level, not in contents.
			if(area_turf.z == borg.z)
				candidate_turfs += area_turf
	var/turf/standable = find_standable_turf(borg, candidate_turfs, get_turf(borg))
	if(!standable)
		return error("Destination unsafe or blocked: no open, safe tile of [chosen.describe()] right now (fire, space or solid objects). Try another area (cyborg_list_areas), or wait for it to clear.")
	return list(standable, "[chosen.name] [ai_api_cyborg_coordinate_text(standable)]")

/// Returns the error for a destination that matched nothing: the case, the closest real area names with coordinates, and how to give a destination.
/datum/ai_api_tool/borg_action/proc/describe_no_such_name(mob/living/silicon/robot/borg, list/entries, destination)
	var/list/closest = ai_api_cyborg_closest_areas(entries, destination, AI_API_BORG_MAX_SUGGESTED_AREAS)
	var/suggestions = length(closest) ? " Closest areas on your level: [ai_api_cyborg_describe_area_entries(closest)]." : ""
	return "No such name: \"[strip_html_simple(destination, AI_API_BORG_MAX_QUERY_LENGTH)]\" is not \"[AI_API_BORG_DEST_AI_EYE]\", coordinates, anything you can see, or an area name on your level.[suggestions] [describe_suggestions(assoc_to_keys(get_visible(borg)), "")] Area names look like \"Medbay Central\" and are matched loosely; give coordinates like \"112,98\" instead, or list places with cyborg_list_areas."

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
