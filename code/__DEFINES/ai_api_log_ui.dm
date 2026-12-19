// Defines of the live AI API activity log interface (code/modules/ai_api/ai_api_activity_log_ui.dm).

/// Name of the tgui interface file.
#define AI_API_LOG_UI_INTERFACE "AiApiActivityLog"
/// Window title.
#define AI_API_LOG_UI_TITLE "AI API Activity Log"
/// Most entries sent when the interface opens, and per "load older" page.
#define AI_API_LOG_UI_PAGE_SIZE 300
/// Entry ids remembered before ids of entries that already left the log are forgotten.
#define AI_API_LOG_UI_MAX_TRACKED (AI_API_ACTIVITY_LOG_CAP * 2)
/// ui_act action that sends an older page of entries.
#define AI_API_LOG_UI_ACTION_OLDER "load_older"
/// Most agents listed in the cost breakdown. The rest are summed into one "others" row.
#define AI_API_COST_UI_MAX_ROWS 20
/// Name of the row that sums the agents beyond AI_API_COST_UI_MAX_ROWS.
#define AI_API_COST_UI_OTHERS_NAME "others"
/// Most items listed in the activity log's sidebar over all agents.
#define AI_API_ACTIVE_ITEMS_MAX 30
/// Longest label or detail sent for a sidebar item.
#define AI_API_ACTIVE_TEXT_MAX 100
/// Sidebar item kind: a queued background job (a search, a route, a scan).
#define AI_API_ACTIVE_KIND_WORK "work"
/// Sidebar item kind: a job the agent promised or was given.
#define AI_API_ACTIVE_KIND_JOB "job"
/// Sidebar item kind: a reminder to wake up later.
#define AI_API_ACTIVE_KIND_REMINDER "reminder"
/// Sidebar item kind: the cyborg's running task.
#define AI_API_ACTIVE_KIND_TASK "task"
/// Sidebar item kind: a watch.
#define AI_API_ACTIVE_KIND_WATCH "watch"
/// Sidebar item kind: an armed trap.
#define AI_API_ACTIVE_KIND_TRAP "trap"
/// Index of the note in a brain's reminder entry.
#define AI_API_REMINDER_NOTE 1
/// Index of the firing world.time in a brain's reminder entry.
#define AI_API_REMINDER_ENDS_AT 2
/// Sidebar item kind: a mission against a person.
#define AI_API_ACTIVE_KIND_MISSION "mission"
