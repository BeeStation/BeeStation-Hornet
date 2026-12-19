/**
 * Search everything the cameras show around the eye by name or type.
 *
 * Unlike look, this does not stop at notable things: it includes items and structures, so it reaches further
 * and finds a named thing in clutter. Only turfs the camera net shows the AI are searched.
 */
/datum/ai_api_tool/awareness/sight/search_view
	name = "search_view"
	description = "Search camera-visible things near the eye (or \"near\") by name or type path, wider than look. Nearest first. Names go to examine; type paths to get_game_data."

/datum/ai_api_tool/awareness/sight/search_view/build_input_schema()
	var/list/properties = list(
		"query" = text_property("Text in a name or type path. Empty lists all of the kind.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"kind" = choice_property("Kind to return. Default any.", AI_API_AWARE_SEARCH_KINDS),
		"near" = text_property("Search here instead of the eye: \"x,y\", area or name from look. Camera-visible tiles only.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"range" = number_property("Tiles to search. Default [AI_API_AWARE_SEARCH_DEFAULT_RANGE].", 1, AI_API_AWARE_SEARCH_MAX_RANGE),
	)
	return make_schema(properties)

/datum/ai_api_tool/awareness/sight/search_view/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/problem = get_problem(viewer)
	if(problem)
		return error(problem)
	var/query = LOWER_TEXT(get_text_arg(input, "query", AI_API_AWARE_MAX_QUERY_LENGTH) || "")
	var/kind = get_choice_arg(input, "kind", AI_API_AWARE_SEARCH_KINDS) || AI_API_AWARE_SEARCH_KIND_ANY
	if(!query && kind == AI_API_AWARE_SEARCH_KIND_ANY && !uncapped)
		return error("Neither query nor kind was given. Set query to a name or type fragment, set kind, or call look for an overview.")
	var/range = round(get_number_arg(input, "range", 1, AI_API_AWARE_SEARCH_MAX_RANGE) || AI_API_AWARE_SEARCH_DEFAULT_RANGE)
	var/turf/focus = resolve_near(viewer, get_text_arg(input, "near", AI_API_AWARE_MAX_QUERY_LENGTH))
	if(istext(focus))
		return error(focus)
	var/datum/ai_api_scan/scan = viewer.ai_api_new_scan()
	var/list/labelled = scan.label(scan.collect_all(viewer, range, focus))
	var/list/lines = list()
	var/found = 0
	for(var/label in labelled)
		var/atom/movable/thing = labelled[label]
		if(!matches_kind(thing, kind) || !matches_query(thing, query))
			continue
		if(found++ < result_cap(AI_API_AWARE_SEARCH_MAX_RESULTS))
			lines += "[label] [handle_tag(viewer, thing)] | [thing.type] | [describe_offset(scan.center, thing)]"
	if(!found)
		return success(get_empty_text(brain, query, range))
	if(found > length(lines))
		var/hidden = found - length(lines)
		lines += "...and [hidden] more. Narrow the query or range."
		add_large_search_hint(lines, "view", hidden)
	return success("[location_prefix] [get_eye_area_name(viewer)]. [found] match[found == 1 ? "" : "es"]:\n[lines.Join("\n")]")

/// Returns the answer for a search that found nothing. Overridden for cyborgs, which are told about their AI.
/datum/ai_api_tool/awareness/sight/search_view/proc/get_empty_text(datum/ai_api_brain/brain, query, range)
	return "[AI_API_SEARCH_EMPTY_PREFIX] within [range] tiles matches. Try these together in one response: another kind, range [AI_API_AWARE_SEARCH_MAX_RANGE], near set to an area name, or a shorter query."

/// Returns the tile "near" names, null if none was given, or error text. Coordinates, then areas, then things the eye sees.
/datum/ai_api_tool/awareness/sight/search_view/proc/resolve_near(mob/living/silicon/viewer, near)
	if(!near)
		return null
	var/turf/eye_turf = get_turf(viewer.ai_api_view_origin())
	var/turf/spot = ai_api_parse_coords(near, eye_turf.z) || ai_api_area_turf(near, eye_turf)
	if(spot)
		return spot
	var/list/area_names = ai_api_close_area_names(near)
	if(length(area_names) > 1)
		return "\"near\" matches several areas: [describe_candidates(area_names)]. Use a longer or exact area name, or \"x,y\"."
	var/datum/ai_api_scan/scan = viewer.ai_api_new_scan()
	var/list/labelled = scan.label(scan.collect_all(viewer, AI_API_AWARE_SEARCH_MAX_RANGE))
	var/handled = lookup_handle(viewer, near)
	if(!isnull(handled))
		var/found = find_handled(handled, labelled)
		return istext(found) ? found : get_turf(found)
	var/list/matches = find_matches(assoc_to_keys(labelled), near)
	if(length(matches) == 1)
		return get_turf(labelled[matches[1]])
	return "\"near\" must be coordinates \"x,y\", an area name, or the unique name of something your eye sees[length(matches) ? " (it matches [describe_candidates(matches)])" : ""]. Leave it out to search around the eye."

/// Returns TRUE if the thing's name or type path contains the query. An empty query matches everything.
/datum/ai_api_tool/awareness/sight/search_view/proc/matches_query(atom/movable/thing, query)
	if(!query)
		return TRUE
	return findtext(LOWER_TEXT(thing.name), query) || findtext("[thing.type]", query)

/// Returns TRUE if the thing is of the requested kind.
/datum/ai_api_tool/awareness/sight/search_view/proc/matches_kind(atom/movable/thing, kind)
	switch(kind)
		if(AI_API_AWARE_SEARCH_KIND_CREATURE)
			return isliving(thing)
		if(AI_API_AWARE_SEARCH_KIND_ITEM)
			return isitem(thing)
		if(AI_API_AWARE_SEARCH_KIND_DOOR)
			return istype(thing, /obj/machinery/door)
		if(AI_API_AWARE_SEARCH_KIND_MACHINE)
			return ismachinery(thing)
		if(AI_API_AWARE_SEARCH_KIND_STRUCTURE)
			return isstructure(thing)
	return TRUE

/// Returns where a thing is relative to the eye, with its coordinates.
/datum/ai_api_tool/awareness/sight/search_view/proc/describe_offset(turf/center, atom/thing)
	var/distance = get_dist(center, thing)
	if(distance <= 0)
		return "at the eye [ai_api_coord_text(thing)]"
	return "[distance] tile[distance == 1 ? "" : "s"] [dir2text(get_dir(center, thing))] [ai_api_coord_text(thing)]"

/// Returns every visible, named thing on the turfs the viewer sees within range of the focus tile (its eye or body if none), nearest first.
/datum/ai_api_scan/proc/collect_all(mob/living/silicon/viewer, range, turf/focus)
	center = focus || get_turf(viewer.ai_api_view_origin())
	if(!center)
		return list()
	var/list/things_by_distance = new /list(range + 1)
	for(var/turf/seen as anything in RANGE_TURFS(range, center))
		if(!can_see_turf(viewer, seen))
			continue
		var/ring = ring_index(seen, range)
		for(var/atom/movable/thing as anything in seen)
			if(is_searchable(viewer, thing))
				add_to_ring(things_by_distance, ring, thing)
	var/list/things = list()
	for(var/list/ring_things in things_by_distance) // Not as anything: empty rings are null.
		things += ring_things
	return things

/// Returns TRUE for things a player AI could see and click: not hidden, not abstract effects, and named.
/datum/ai_api_scan/proc/is_searchable(mob/living/silicon/viewer, atom/movable/thing)
	if(thing == viewer || thing == viewer.ai_api_view_origin() || !thing.name)
		return FALSE
	if(thing.invisibility > viewer.see_invisible || thing.mouse_opacity == MOUSE_OPACITY_TRANSPARENT)
		return FALSE
	return !iseffect(thing)
