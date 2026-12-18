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
