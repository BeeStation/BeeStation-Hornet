// The one eye is shared. Whichever mind moves it is remembered for the state line, and whichever mind started a camera track owns it:
// when the other mind moves the eye or stops the track, the track ends and its owner gets one event saying so.

/// What the eye and the track were before a tool ran.
/datum/ai_api_eye_snapshot
	/// The tile of the eye.
	var/turf/eye_turf
	/// The creature being tracked, if any.
	var/mob/tracked

/datum/ai_api_eye_snapshot/New(mob/living/silicon/ai/ai)
	. = ..()
	if(!istype(ai))
		return
	eye_turf = get_turf(ai.eyeobj)
	tracked = ai.ai_tracking_target

/// The mind (AI_API_TIER_*) that moved the eye last, or null when nobody has since the AI began. Held by the front desk.
/datum/ai_api_brain/ai/var/eye_mover
/// The mind (AI_API_TIER_*) that started the camera track now running, or null.
/datum/ai_api_brain/ai/var/track_owner
/// The name of the creature the owner tracks, for the event that tells it the track stopped.
/datum/ai_api_brain/ai/var/track_target_name

/// Looks at what a tool call did to the eye and the track, and tells the other mind what it needs to know.
/datum/ai_api_brain/ai/proc/note_tool_effects(list/block, datum/ai_api_tool_result/result, datum/ai_api_eye_snapshot/before)
	var/mob/living/silicon/ai/ai_pawn = pawn
	if(!istype(ai_pawn) || QDELETED(src))
		return
	var/datum/ai_api_brain/ai/primary = get_primary()
	var/mob/tracked_now = ai_pawn.ai_tracking_target
	var/track_changed = tracked_now != before.tracked
	if(before.tracked && track_changed)
		primary.end_track_for_other_mind(src, block["name"])
	if(tracked_now && track_changed)
		primary.track_owner = tier_role
		primary.track_target_name = tracked_now.name
	else if(!tracked_now)
		primary.track_owner = null
	if(get_dist(get_turf(ai_pawn.eyeobj), before.eye_turf) >= AI_API_TIERS_EYE_MOVED_TILES && (!tracked_now || track_changed))
		primary.eye_mover = tier_role
	if(result && !result.is_error)
		echo_speech_to_front_desk(block)

/// Tells the owner of the track that stopped, once, if it is not the mind that stopped it. The owner is held on this brain, the front desk.
/datum/ai_api_brain/ai/proc/end_track_for_other_mind(datum/ai_api_brain/ai/actor, tool_name)
	var/owner_role = track_owner
	track_owner = null
	if(!owner_role || owner_role == actor.tier_role)
		return
	var/datum/ai_api_brain/ai/owner = get_mind(owner_role)
	owner?.queue_event(AI_API_EVENT_SYSTEM, "Your camera track of [escape_untrusted_text(track_target_name, AI_API_SILICON_MAX_NAME_LENGTH)] stopped: your [actor.get_mind_name()] moved the eye with [tool_name].")

/// Returns the line of the context block about the eye's mover, or "".
/datum/ai_api_brain/ai/proc/get_eye_mover_text()
	var/datum/ai_api_brain/ai/primary = get_primary()
	if(!primary.eye_mover || !primary.planner)
		return ""
	return " (moved by [primary.eye_mover == AI_API_TIER_PLANNER ? AI_API_TIERS_PLANNER_NAME : AI_API_TIERS_FRONT_DESK_NAME])"
