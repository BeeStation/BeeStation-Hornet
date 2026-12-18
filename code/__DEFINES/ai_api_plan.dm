// Limits and wording of the task_list tool (code/modules/ai_api/knowledge/plan/).

/// The most items a task list can hold.
#define AI_API_TASK_LIST_MAX_ITEMS 25
/// The longest text of one item, in characters.
#define AI_API_TASK_LIST_MAX_TEXT 160

/// Item status: not started.
#define AI_API_TASK_PENDING "pending"
/// Item status: being worked on right now. Aim for exactly one.
#define AI_API_TASK_IN_PROGRESS "in_progress"
/// Item status: finished and checked.
#define AI_API_TASK_DONE "done"

/// Command: replace the whole list.
#define AI_API_TASK_COMMAND_SET "set"
/// Command: change the status of one item.
#define AI_API_TASK_COMMAND_UPDATE "update"
/// Command: append one item.
#define AI_API_TASK_COMMAND_ADD "add"
/// Command: empty the list.
#define AI_API_TASK_COMMAND_CLEAR "clear"
/// Command: show the list.
#define AI_API_TASK_COMMAND_VIEW "view"

/// Tag around the list in the trailing context.
#define AI_API_TASK_CONTEXT_TAG "task_list"
