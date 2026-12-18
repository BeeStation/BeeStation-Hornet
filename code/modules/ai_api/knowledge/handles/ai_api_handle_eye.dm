// The AI's eye follows what its tools name: a handle or coordinates that are out of the eye's reach but covered by cameras.

/// Returns the tile a handle or "x,y" query names for the viewer, or null if the query is a name, or names nothing.
/datum/ai_api_tool/proc/get_query_turf(mob/living/silicon/ai/ai, query)
	if(ai_api_looks_like_handle(query))
		return get_turf(ai_api_handle_table_of(ai)?.resolve(query))
	var/turf/eye_turf = get_turf(ai.eyeobj)
	return eye_turf ? ai_api_parse_coords(query, eye_turf.z) : null

/**
 * Moves the AI's eye to what the query names, if that is beyond the eye's reach but on a tile the cameras cover, and
 * adds "(eye moved to x,y)" to the next result. Does nothing for a cyborg, for a name, or for an uncovered tile, so
 * it gives the AI no reach it did not have: the tool's own checks still run on what it finds.
 */
/datum/ai_api_tool/proc/follow_with_eye(mob/living/silicon/viewer, query)
	var/mob/living/silicon/ai/ai = viewer
	if(!istype(ai) || QDELETED(ai.eyeobj) || !istext(query))
		return
	var/turf/spot = get_query_turf(ai, query)
	var/turf/eye_turf = get_turf(ai.eyeobj)
	if(!spot || !eye_turf)
		return
	if(spot.z == eye_turf.z && get_dist(eye_turf, spot) <= AI_API_AWARE_LOOK_MAX_RANGE)
		return
	if(ai_api_move_eye_to(ai, spot))
		pending_note = "(eye moved to [spot.x],[spot.y])"
