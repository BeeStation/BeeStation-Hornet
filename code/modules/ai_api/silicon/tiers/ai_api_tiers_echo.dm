// What the planner said in game is not in the front desk's history, so the front desk is told, without being woken.

/// When the planner spoke, gives the front desk a one-line note of it. Only the planner's speech is echoed: the planner reads the front desk's in its digest.
/datum/ai_api_brain/ai/proc/echo_speech_to_front_desk(list/block)
	if(tier_role != AI_API_TIER_PLANNER)
		return
	var/tool_name = block["name"]
	if(!(tool_name in AI_API_TIERS_SPEECH_TOOL_NAMES))
		return
	var/list/input = block["input"]
	var/spoken = islist(input) ? (input["message"] || input["text"]) : null
	var/datum/ai_api_brain/ai/primary = get_primary()
	var/datum/ai_api_event/note = primary.queue_event(AI_API_EVENT_PLANNER_INFO, "Your planner spoke with [tool_name]: [strip_html_simple("[spoken || ""]", AI_API_TIERS_SPEECH_ECHO_LENGTH)]")
	if(note)
		note.info_only = TRUE
		primary.trim_info_events()
