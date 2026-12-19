// Defines for the report_issue tool: out-of-character feedback from the AI and cyborgs to the developers.

/// File the reports are appended to, relative to the world. Gitignored through /data/**/*.
#define AI_API_ISSUES_FILE "data/ai_api/issues.md"
/// File the full report file is moved to when it grows past AI_API_ISSUES_MAX_FILE_BYTES. Replaces an older copy.
#define AI_API_ISSUES_OLD_FILE "data/ai_api/issues.old.md"
/// Size in bytes after which the next report starts a new file.
#define AI_API_ISSUES_MAX_FILE_BYTES 1000000
/// Most reports one brain can send in a round.
#define AI_API_ISSUES_MAX_PER_BRAIN 30
/// Longest summary and details, in characters.
#define AI_API_ISSUE_MAX_SUMMARY 120
#define AI_API_ISSUE_MAX_DETAILS 600
/// Longest tool name and brain name written to the file.
#define AI_API_ISSUE_MAX_NAME 80
/// Tool calls of the reporting brain written with each report, and the characters kept of each result.
#define AI_API_ISSUE_RECENT_CALLS 3
#define AI_API_ISSUE_MAX_RESULT 200
/// Activity log entries searched for the recent tool calls.
#define AI_API_ISSUE_SEARCH_ENTRIES 200

// Kinds of report.
#define AI_API_ISSUE_KIND_BUG "bug"
#define AI_API_ISSUE_KIND_TOOL "tool"
#define AI_API_ISSUE_KIND_TASK "task"
#define AI_API_ISSUE_KIND_KNOWLEDGE "knowledge"
#define AI_API_ISSUE_KIND_OTHER "other"
/// Every kind accepted by the tool.
#define AI_API_ISSUE_KINDS list(AI_API_ISSUE_KIND_BUG, AI_API_ISSUE_KIND_TOOL, AI_API_ISSUE_KIND_TASK, AI_API_ISSUE_KIND_KNOWLEDGE, AI_API_ISSUE_KIND_OTHER)

/// Activity log kind of a filed report, so it shows in the live activity log.
#define AI_API_ACTIVITY_ISSUE "issue"
