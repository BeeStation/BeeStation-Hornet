/**
 * Moves the AI's eye to what a tool acts on, so the model does not need camera_goto first.
 *
 * Both minds of one AI (the front desk and the planner) share the one eye and may move it under each other, so every
 * tool that needs a view puts the eye where it needs it. The eye only ever goes where the cameras show a tile, by the
 * same check camera_goto uses, so the AI sees nothing a player AI could not.
 */
/datum/ai_api_brain/ai
	/// How far from the eye, in tiles, a target counts as already in view.
	var/eye_view_range = AI_API_EYE_VIEW_RANGE

/**
 * Makes sure the target is in the eye's view, moving the eye to it if it is not.
 *
 * Returns null if the target is already in view and the eye stayed. Otherwise returns a result: a success whose text is
 * a note such as "Eye moved to Medbay Central.", or an error saying that no camera covers the target.
 */
/datum/ai_api_brain/ai/proc/ensure_eye_view(atom/target)
	var/mob/living/silicon/ai/ai = pawn
	if(!istype(ai) || QDELETED(ai.eyeobj))
		return new /datum/ai_api_tool_result("You have no eye to move.", TRUE)
	var/turf/spot = get_turf(target)
	if(!spot)
		return new /datum/ai_api_tool_result("That is nowhere on the map, so your eye cannot go to it.", TRUE)
	if(is_in_eye_view(ai, spot))
		return null
	if(!ai_api_move_eye_to(ai, spot))
		return new /datum/ai_api_tool_result(describe_uncovered(spot), TRUE)
	return new /datum/ai_api_tool_result("Eye moved to [get_area_name(spot, TRUE)].", FALSE)

/// Returns TRUE if the tile is on the eye's level, within the view range of the eye, and shown by the cameras.
/datum/ai_api_brain/ai/proc/is_in_eye_view(mob/living/silicon/ai/ai, turf/spot)
	var/turf/eye_turf = get_turf(ai.eyeobj)
	if(!eye_turf || eye_turf.z != spot.z || get_dist(eye_turf, spot) > eye_view_range)
		return FALSE
	return ai_api_turf_covered(spot)

/// Returns the error for a tile no camera covers, with the nearest tile that is covered if there is one.
/datum/ai_api_brain/ai/proc/describe_uncovered(turf/spot)
	var/turf/nearest = ai_api_nearest_covered_turf(spot)
	var/hint = nearest ? "The nearest covered tile is [ai_api_coord_text(nearest)] in [get_area_name(nearest, TRUE)]: camera_goto there." : "Use camera_list to find a covered area."
	return "No camera covers [ai_api_coord_text(spot)] in [get_area_name(spot, TRUE)], so you cannot see it and your eye did not move. [hint]"
