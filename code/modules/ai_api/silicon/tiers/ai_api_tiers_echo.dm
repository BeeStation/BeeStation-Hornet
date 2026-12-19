// The planner never speaks in game. What it tells its cyborgs is not in the front desk's history, so the front desk is told, without being woken,
// to keep it from saying the same thing again. The planner's tool that talks to cyborgs calls note_planner_told_cyborgs().

/// Gives the front desk a one-line, information-only note of what the planner told its cyborgs. Does nothing for a brain that is not a planner.
/datum/ai_api_brain/ai/proc/note_planner_told_cyborgs(text)
	if(tier_role != AI_API_TIER_PLANNER)
		return
	var/datum/ai_api_brain/ai/primary = get_primary()
	var/datum/ai_api_event/note = primary.queue_event(AI_API_EVENT_PLANNER_INFO, "Your planner told the cyborgs: [strip_html_simple("[text || ""]", AI_API_TIERS_SPEECH_ECHO_LENGTH)]. Do not repeat it.")
	if(note)
		note.info_only = TRUE
		note.priority = AI_API_PRIORITY_LOW
		primary.trim_info_events()
