// Where a deliver mission takes the target.

/**
 * Sets the delivery point of the mission from the text: a #handle, coordinates "x,y" or an area name. Returns null on
 * success, or the reason it cannot be used. The tool gives the text its handles and its viewer.
 */
/datum/ai_api_mission/proc/set_delivery(datum/ai_api_tool/tool, datum/ai_api_brain/ai/ai_brain, query)
	var/found = tool.lookup_handle(ai_brain.pawn, query)
	if(istext(found))
		return found
	if(!isnull(found))
		var/atom/thing = found
		if(!get_turf(thing))
			return "[tool.echo_text(query)] is nowhere on the map, so nothing can be delivered there."
		delivery_point = WEAKREF(thing)
		delivery_label = "[strip_html_simple(thing.name, AI_API_MISSION_MAX_DELIVERY_LENGTH)] [ai_api_coord_text(thing)]"
		return null
	var/mob/living/silicon/ai/ai = ai_brain.pawn
	var/turf/origin = get_turf(ai.ai_api_view_origin())
	var/turf/spot = origin ? ai_api_parse_coords(query, origin.z) : null
	if(spot)
		delivery_point = WEAKREF(spot)
		delivery_label = "the tile [ai_api_coord_text(spot)]"
		return null
	var/list/areas = ai_api_find_areas(query)
	if(!length(areas))
		return "[tool.echo_text(query)] is not a #handle, coordinates \"x,y\" or one area name. Use a handle a listing showed, \"x,y\", or an area name from area_info."
	delivery_areas = areas.Copy()
	var/area/first = areas[1]
	delivery_label = strip_html_simple(first.name, AI_API_MISSION_MAX_DELIVERY_LENGTH)
	return null

/// Returns the delivery point as a cyborg can be told: an area name or "x,y". Used in the drag_to command.
/datum/ai_api_mission/proc/get_delivery_destination()
	if(length(delivery_areas))
		var/area/first = delivery_areas[1]
		return strip_html_simple(first.name, AI_API_MISSION_MAX_DELIVERY_LENGTH)
	var/turf/point_turf = get_turf(delivery_point?.resolve())
	var/coords = point_turf ? ai_api_coord_text(point_turf) : ""
	return replacetext(replacetext(coords, "(", ""), ")", "")
