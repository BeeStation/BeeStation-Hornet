#define AI_API_ACTIVITY_FILTER_ALL "All"
#define AI_API_ACTIVITY_WINDOW_ID "ai_api_activity_log"
#define AI_API_ACTIVITY_WINDOW_WIDTH 800
#define AI_API_ACTIVITY_WINDOW_HEIGHT 600

/// Every kind of activity entry, for the filter list.
GLOBAL_LIST_INIT(ai_api_activity_kinds, list(
	AI_API_ACTIVITY_TOOL_CALL,
	AI_API_ACTIVITY_SAY,
	AI_API_ACTIVITY_MODEL_TEXT,
	AI_API_ACTIVITY_THINKING,
	AI_API_ACTIVITY_EVENT,
	AI_API_ACTIVITY_LAW_CHANGE,
	AI_API_ACTIVITY_COMPACTION,
	AI_API_ACTIVITY_MEMORY_WRITE,
	AI_API_ACTIVITY_ERROR,
	AI_API_ACTIVITY_CONTROL,
))

/client/proc/ai_api_activity_log()
	set name = "AI API Activity Log"
	set category = "OOC"
	set desc = "View what the Claude-controlled AI has done."

	if(!SSai_api || !SSai_api.can_control(src))
		to_chat(src, span_warning("You do not have access to the AI API activity log."))
		return
	show_ai_api_activity_log()

/// Asks for a filter and entry count, then shows the activity log. Re-checks access after each input.
/client/proc/show_ai_api_activity_log()
	var/list/filters = list(AI_API_ACTIVITY_FILTER_ALL) + GLOB.ai_api_activity_kinds
	var/filter = tgui_input_list(src, "Which kind of entry?", "AI API Activity Log", filters, AI_API_ACTIVITY_FILTER_ALL)
	if(!(filter in filters) || !SSai_api.can_control(src))
		return
	var/count = tgui_input_number(src, "How many of the newest entries?", "AI API Activity Log", AI_API_ACTIVITY_DEFAULT_VIEW, AI_API_ACTIVITY_MAX_VIEW, 1)
	if(!isnum(count) || !SSai_api.can_control(src))
		return
	count = clamp(round(count), 1, AI_API_ACTIVITY_MAX_VIEW)
	var/datum/browser/popup = new(mob, AI_API_ACTIVITY_WINDOW_ID, "AI API Activity Log", AI_API_ACTIVITY_WINDOW_WIDTH, AI_API_ACTIVITY_WINDOW_HEIGHT)
	popup.set_content(render_ai_api_activity_log(filter == AI_API_ACTIVITY_FILTER_ALL ? null : filter, count))
	popup.open()

/// Builds the html for the newest entries. Every field is html-encoded because it can contain untrusted text.
/client/proc/render_ai_api_activity_log(kind_filter, count)
	var/list/rows = list("<table border='1' cellpadding='3'><tr><th>Time</th><th>Source</th><th>Kind</th><th>Text</th></tr>")
	for(var/datum/ai_api_activity_entry/entry as anything in SSai_api.activity_log.get_recent(count, kind_filter))
		rows += "<tr><td>[html_encode(entry.station_time)]</td><td>[html_encode(entry.source)]</td><td>[html_encode(entry.kind)]</td><td>[html_encode(entry.text)]</td></tr>"
	rows += "</table>"
	return rows.Join()

#undef AI_API_ACTIVITY_FILTER_ALL
#undef AI_API_ACTIVITY_WINDOW_ID
#undef AI_API_ACTIVITY_WINDOW_WIDTH
#undef AI_API_ACTIVITY_WINDOW_HEIGHT
