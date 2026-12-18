/**
 * Search everything the cameras show around the eye by name or type.
 *
 * Unlike look, this does not stop at notable things: it includes items and structures, so it reaches further
 * and finds a named thing in clutter. Only turfs the camera net shows the AI are searched.
 */
/datum/ai_api_tool/awareness/sight/search_view
	name = "search_view"
	description = "Search everything your cameras show around the eye by name or type, out to a wider range than look. Matches names (\"crowbar\", \"Captain\") and type paths (\"airlock\", \"/obj/item/gun\"). Nearest first. Use the listed names with examine; use the type path with get_game_data."

/datum/ai_api_tool/awareness/sight/search_view/build_input_schema()
	var/list/properties = list(
		"query" = text_property("Text to find in a name or type path. Leave empty to list everything of the given kind.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"kind" = choice_property("Only return this kind of thing. Default any.", AI_API_AWARE_SEARCH_KINDS),
		"range" = number_property("How many tiles around the eye to search. Default [AI_API_AWARE_SEARCH_DEFAULT_RANGE].", 1, AI_API_AWARE_SEARCH_MAX_RANGE),
	)
	return make_schema(properties)

/datum/ai_api_tool/awareness/sight/search_view/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/problem = get_problem(viewer)
	if(problem)
		return error(problem)
	var/query = lowertext(get_text_arg(input, "query", AI_API_AWARE_MAX_QUERY_LENGTH) || "")
	var/kind = get_choice_arg(input, "kind", AI_API_AWARE_SEARCH_KINDS) || AI_API_AWARE_SEARCH_KIND_ANY
	if(!query && kind == AI_API_AWARE_SEARCH_KIND_ANY)
		return error("Neither query nor kind was given. Set query to a name or type fragment, set kind, or call look for an overview.")
	var/range = round(get_number_arg(input, "range", 1, AI_API_AWARE_SEARCH_MAX_RANGE) || AI_API_AWARE_SEARCH_DEFAULT_RANGE)
	var/datum/ai_api_scan/scan = viewer.ai_api_new_scan()
	var/list/labelled = scan.label(scan.collect_all(viewer, range))
	var/list/lines = list()
	var/found = 0
	for(var/label in labelled)
		var/atom/movable/thing = labelled[label]
		if(!matches_kind(thing, kind) || !matches_query(thing, query))
			continue
		if(found++ < AI_API_AWARE_SEARCH_MAX_RESULTS)
			lines += "[label] | [thing.type] | [describe_offset(scan.center, thing)]"
	if(!found)
		return success("Nothing visible within [range] tiles matches.")
	if(found > AI_API_AWARE_SEARCH_MAX_RESULTS)
		lines += "...and [found - AI_API_AWARE_SEARCH_MAX_RESULTS] more. Narrow the query or range."
	return success("[location_prefix] [get_eye_area_name(viewer)]. [found] match[found == 1 ? "" : "es"]:\n[lines.Join("\n")]")

/// Returns TRUE if the thing's name or type path contains the query. An empty query matches everything.
/datum/ai_api_tool/awareness/sight/search_view/proc/matches_query(atom/movable/thing, query)
	if(!query)
		return TRUE
	return findtext(lowertext(thing.name), query) || findtext("[thing.type]", query)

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

/// Returns where a thing is relative to the eye.
/datum/ai_api_tool/awareness/sight/search_view/proc/describe_offset(turf/center, atom/thing)
	var/distance = get_dist(center, thing)
	if(!distance)
		return "at the eye"
	return "[distance] tile[distance == 1 ? "" : "s"] [dir2text(get_dir(center, thing))]"

/// Returns every visible, named thing on the turfs the viewer sees within range of its eye or body, nearest first.
/datum/ai_api_scan/proc/collect_all(mob/living/silicon/viewer, range)
	center = get_turf(viewer.ai_api_view_origin())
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
