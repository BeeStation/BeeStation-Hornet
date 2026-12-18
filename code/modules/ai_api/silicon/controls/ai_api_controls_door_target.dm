/**
 * Shared code of the tools that act on one door the eye can see, found by name or by coordinates.
 *
 * Not offered to the model itself, only its subtypes are.
 */
/datum/ai_api_tool/awareness/control/door_base
	/// The kind of door the tool finds.
	var/door_type = /obj/machinery/door
	/// What the door is called in errors.
	var/noun = "door"
	/// The handles of the brain that last used the tool, so results can name the door by its handle.
	var/datum/ai_api_handle_table/handles

/// Returns the door the query names, as a name shown by look or as "x,y", or an error text. Only doors the viewer sees and may click are found.
/datum/ai_api_tool/awareness/control/door_base/proc/find_door(mob/living/silicon/viewer, query)
	handles = ai_api_handle_table_of(viewer)
	follow_with_eye(viewer, query)
	var/turf/eye_turf = get_turf(viewer.ai_api_view_origin())
	var/turf/spot = eye_turf ? ai_api_parse_coords(query, eye_turf.z) : null
	if(!spot)
		var/found = find_visible(viewer, door_type, query, noun)
		return istext(found) ? "[found] You can also give coordinates as \"x,y\" on your eye's level, for example \"[eye_turf?.x],[eye_turf?.y]\"." : found
	var/list/visible = get_visible(viewer, door_type)
	var/list/seen_here = list()
	for(var/label in visible)
		var/atom/candidate = visible[label]
		if(get_turf(candidate) == spot)
			return candidate
		seen_here += "[label] [ai_api_coord_text(candidate)]"
	return "No [noun] at [ai_api_coord_text(spot)] is in view of your eye. In view: [length(seen_here) ? describe_candidates(seen_here) : "none"]. Coordinates are \"x,y\" on your eye's level. Move closer (camera_goto), or use the name shown by look."

/// Returns the door's name and coordinates, as results and refusals call it.
/datum/ai_api_tool/awareness/control/door_base/proc/describe_door(obj/machinery/door/door)
	return "[door.name] [ai_api_handle_tag(handles, door)] [ai_api_coord_text(door)]"
