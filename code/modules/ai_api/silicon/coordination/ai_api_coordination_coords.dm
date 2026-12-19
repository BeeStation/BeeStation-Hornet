/**
 * Coordinates for the AI's tools: writing "(x,y)" after things, and turning "x,y" from the model back into a tile.
 *
 * Coordinates are the one name every silicon agrees on, so the AI gives them to its cyborgs.
 */

/// Returns "(x,y)" for the tile the thing is on, or an empty text if it is nowhere.
/proc/ai_api_coord_text(atom/thing)
	var/turf/spot = get_turf(thing)
	if(!spot)
		return ""
	return "([spot.x],[spot.y])"

/// Returns the tile at coordinates written as "x,y" or "(x,y)" on the given level, or null if the text is not coordinates or they are off the map.
/proc/ai_api_parse_coords(text, z_level)
	var/static/regex/coord_regex = regex(@"^(?:.*\S\s*\(|\(?)\s*(\d{1,3})\s*,\s*(\d{1,3})\s*\)?$") // A name before the brackets is ignored: "Chemistry (103,102)".
	if(!istext(text) || length(text) > AI_API_COORD_MAX_QUERY_LENGTH || !coord_regex.Find(text))
		return null
	var/x_coord = text2num(coord_regex.group[1])
	var/y_coord = text2num(coord_regex.group[2])
	if(x_coord < 1 || y_coord < 1 || x_coord > world.maxx || y_coord > world.maxy)
		return null
	return locate(x_coord, y_coord, z_level)

/// Returns where a thing is as "Area name (x,y)" for an error that sends the model there, or "somewhere out of reach" if it is nowhere.
/proc/ai_api_where_text(atom/thing)
	var/turf/spot = get_turf(thing)
	if(!spot)
		return "somewhere out of reach"
	return "[strip_html_simple(get_area_name(spot, TRUE), AI_API_COORD_MAX_QUERY_LENGTH)] ([spot.x],[spot.y])"

/// Returns the first door of any kind on the tile, or null.
/proc/ai_api_door_on_tile(turf/spot)
	for(var/obj/machinery/door/door in spot)
		return door
	return null

/// Returns whether the cameras show the AI this tile.
/proc/ai_api_turf_covered(turf/spot)
	return !!spot && GLOB.cameranet.checkTurfVis(spot)

/// Returns the camera-covered tile nearest to the given one within the search range, or null if none is.
/proc/ai_api_nearest_covered_turf(turf/spot)
	var/turf/best
	for(var/turf/candidate as anything in RANGE_TURFS(AI_API_COORD_NEAREST_COVERED_RANGE, spot))
		if(!ai_api_turf_covered(candidate))
			continue
		if(!best || get_dist(spot, candidate) < get_dist(spot, best))
			best = candidate
	return best

/**
 * Moves the AI's eye onto the target's tile if the cameras cover it, so the eye follows what the AI acts on.
 *
 * Returns TRUE if the eye is there afterwards, FALSE if the tile is not covered or the AI has no eye.
 */
/proc/ai_api_move_eye_to(mob/living/silicon/ai/ai, atom/target)
	var/turf/spot = get_turf(target)
	if(!ai || QDELETED(ai.eyeobj) || !ai_api_turf_covered(spot))
		return FALSE
	if(get_turf(ai.eyeobj) == spot)
		return TRUE
	if(ai.ai_tracking_target)
		ai.ai_stop_tracking()
	ai.eyeobj.setLoc(spot)
	return get_turf(ai.eyeobj) == spot

/// Returns the walkable tile, on the same level as from_turf and nearest to it, of the one area whose name is the query (exactly, or by a unique start). Null if no or several areas match. With only_covered, only tiles the cameras show count.
/proc/ai_api_area_turf(query, turf/from_turf, only_covered = FALSE)
	var/lowered = lowertext(query)
	var/area/found
	for(var/area/candidate as anything in get_sorted_areas())
		var/lowered_name = lowertext(candidate.name)
		if(lowered_name == lowered)
			found = candidate
			break
		if(findtext(lowered_name, lowered) == 1)
			if(found && found.name != candidate.name)
				return null
			found = candidate
	if(!found)
		return null
	var/turf/nearest
	for(var/turf/candidate in found.get_turfs_by_zlevel(from_turf.z)) // Areas keep turfs in lists by level, not in contents.
		if(candidate.z != from_turf.z || candidate.density)
			continue
		if(nearest && get_dist(from_turf, candidate) >= get_dist(from_turf, nearest))
			continue
		if(only_covered && !ai_api_turf_covered(candidate))
			continue
		nearest = candidate
	return nearest
