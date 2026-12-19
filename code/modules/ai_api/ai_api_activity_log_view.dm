/// tgui state that only lets the API key owner and admins use the activity log. Checked on every update and action.
/datum/ui_state/ai_api_activity_log_state

/datum/ui_state/ai_api_activity_log_state/can_use_topic(src_object, mob/user)
	if(SSai_api?.can_control(user?.client))
		return UI_INTERACTIVE
	return UI_CLOSE

GLOBAL_DATUM_INIT(ai_api_activity_log_state, /datum/ui_state/ai_api_activity_log_state, new)

/// Every kind of activity entry, for the kind filter.
GLOBAL_LIST_INIT(ai_api_activity_kinds, list(
	AI_API_ACTIVITY_TOOL_CALL,
	AI_API_ACTIVITY_TOOL_RESULT,
	AI_API_ACTIVITY_SAY,
	AI_API_ACTIVITY_MODEL_TEXT,
	AI_API_ACTIVITY_THINKING,
	AI_API_ACTIVITY_EVENT,
	AI_API_ACTIVITY_LAW_CHANGE,
	AI_API_ACTIVITY_COMPACTION,
	AI_API_ACTIVITY_MEMORY_WRITE,
	AI_API_ACTIVITY_ERROR,
	AI_API_ACTIVITY_CONTROL,
	AI_API_ACTIVITY_USAGE,
	AI_API_ACTIVITY_ISSUE,
))

/client/proc/ai_api_activity_log()
	set name = "AI API Activity Log"
	set category = "OOC"
	set desc = "Watch what the Claude-controlled AI and cyborgs are doing, live."

	if(!SSai_api || !SSai_api.can_control(src))
		to_chat(src, span_warning("You do not have access to the AI API activity log."))
		return
	show_ai_api_activity_log()

/// Opens the live activity log interface. Each call makes its own interface with its own cursor.
/client/proc/show_ai_api_activity_log()
	if(!SSai_api || !SSai_api.can_control(src) || !mob)
		return
	var/datum/ai_api_activity_log_ui/log_ui = new()
	log_ui.ui_interact(mob)
