// The AI's eye follows what its tools name: a handle, coordinates or area that are out of the eye's reach but covered by cameras.

/// Returns the tile a handle or "x,y" query names for the viewer, or null if the query is a name, or names nothing. With allow_area, a unique area name gives its nearest camera-covered tile.
/datum/ai_api_tool/proc/get_query_turf(mob/living/silicon/ai/ai, query, allow_area = FALSE)
	if(ai_api_looks_like_handle(query))
		return get_turf(ai_api_handle_table_of(ai)?.resolve(query))
	var/turf/eye_turf = get_turf(ai.eyeobj)
	if(!eye_turf)
		return null
	return ai_api_parse_coords(query, eye_turf.z) || (allow_area ? ai_api_area_turf(query, eye_turf, TRUE) : null)

/**
 * Moves the AI's eye to what the query names, if it is out of the eye's view but on a tile the cameras cover, and puts
 * "Eye moved to <area>." before the next result. If no camera covers it, the next result starts with that error instead.
 * Does nothing for a cyborg or for a name (tools find named things with find_visible), so it gives the AI no reach it
 * did not have: the tool's own checks still run on what it finds.
 */
/datum/ai_api_tool/proc/follow_with_eye(mob/living/silicon/viewer, query, allow_area = FALSE)
	var/mob/living/silicon/ai/ai = viewer
	if(!istype(ai) || QDELETED(ai.eyeobj) || !istext(query))
		return
	var/turf/spot = get_query_turf(ai, query, allow_area)
	if(spot)
		follow_eye_to(ai, spot)

/// Moves the AI's eye to the target if it is not in view, and notes the move or the lack of cameras for the next result. Returns TRUE if the target is in view afterwards. Always TRUE for a cyborg, which has its own body.
/datum/ai_api_tool/proc/follow_eye_to(mob/living/silicon/viewer, atom/target)
	var/datum/ai_api_brain/ai/ai_brain = viewer.get_ai_api_brain()
	if(!istype(ai_brain) || !isAI(viewer))
		return TRUE
	var/datum/ai_api_tool_result/outcome = ai_brain.ensure_eye_view(target)
	if(!outcome)
		return TRUE
	pending_note = outcome.text
	return !outcome.is_error

/**
 * Moves the AI's eye to the place the query names (a handle, "x,y" or area name), for a tool whose argument is a place.
 *
 * Returns error text if the query names no place, or no camera covers it, else null with the note for the next result set.
 * A cyborg is told to move its body instead.
 */
/datum/ai_api_tool/proc/go_to_place(mob/living/silicon/viewer, query)
	if(!isAI(viewer))
		return "Only the AI's eye can look elsewhere. A cyborg looks from where it stands: move with cyborg_move_to."
	var/turf/spot = get_query_turf(viewer, query, TRUE)
	if(!spot)
		return describe_not_a_place(query)
	if(follow_eye_to(viewer, spot))
		return null
	var/problem = pending_note
	pending_note = null
	return problem

/// Returns why the query names no place the eye can go to: an area no camera covers, or nothing it knows.
/datum/ai_api_tool/proc/describe_not_a_place(query)
	var/list/areas = ai_api_find_areas(query)
	if(length(areas))
		var/area/found = areas[1]
		return "[ai_api_display_name(found.name)] has no tile a camera covers, so your eye cannot go there. Call camera_list for the places cameras cover, or give coordinates \"x,y\" of a covered tile."
	return "\"[strip_html_simple(query, AI_API_AWARE_MAX_QUERY_LENGTH)]\" is not a place. Give coordinates \"x,y\", a #handle or an area name."

/// Puts the AI's eye on the thing the tool acts on, so spectators see it, and notes the move for the next result if the thing was out of the eye's view. Does nothing for a cyborg.
/datum/ai_api_tool/proc/center_eye_on(mob/living/silicon/viewer, atom/target)
	if(!isAI(viewer))
		return
	follow_eye_to(viewer, target)
	ai_api_move_eye_to(viewer, target)
