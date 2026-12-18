/// Returns a short line saying where the AI's eye is and who it tracks, for the trailing context. Empty if the AI has no eye.
/datum/ai_api_brain/ai/proc/get_awareness_line()
	var/mob/living/silicon/ai/ai_pawn = pawn
	if(!istype(ai_pawn) || QDELETED(ai_pawn.eyeobj))
		return ""
	var/eye_area = get_area_name(ai_pawn.eyeobj, TRUE) || "nowhere"
	var/mob/living/target = ai_pawn.ai_tracking_target
	if(!target)
		return "Your eye is in [eye_area]. You are not tracking anyone."
	return "Your eye is in [eye_area]. You are tracking [target.name][ai_pawn.reacquire_timer ? " (signal lost, reacquiring)" : ""]."
