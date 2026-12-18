// Cyborg action controller and tools (silicon/cyborg/actions)

// Blackboard keys of /datum/ai_controller/ai_api_cyborg
/// The atom the cyborg is walking to.
#define BB_API_BORG_MOVE_TARGET "ai_api_borg_move_target"
/// The mob the cyborg is following.
#define BB_API_BORG_FOLLOW_TARGET "ai_api_borg_follow_target"
/// The atom the cyborg is using its active item on.
#define BB_API_BORG_USE_TARGET "ai_api_borg_use_target"
/// Text describing the current task, shown to the model.
#define BB_API_BORG_TASK_STATUS "ai_api_borg_task_status"

// Task kinds
#define AI_API_BORG_TASK_MOVE "move"
#define AI_API_BORG_TASK_FOLLOW "follow"
#define AI_API_BORG_TASK_USE "use"

/// Task status text while the cyborg has nothing to do.
#define AI_API_BORG_IDLE_TEXT "Idle."
/// Farthest a task target may be before the controller gives up, in tiles. Replaces the monkey-sized default of 14.
#define AI_API_BORG_MAX_TARGET_DISTANCE 100
/// Longest path the cyborg will plan, in steps.
#define AI_API_BORG_PATH_LENGTH 100
/// How close a follower keeps to the mob it follows, in tiles.
#define AI_API_BORG_FOLLOW_DISTANCE 2
/// A move gives up after this long.
#define AI_API_BORG_MOVE_TIMEOUT (3 MINUTES)
/// A use-on task, walking included, gives up after this long.
#define AI_API_BORG_USE_TIMEOUT (3 MINUTES)
/// Fastest the controller moves the cyborg, in deciseconds per step.
#define AI_API_BORG_MIN_MOVE_DELAY 1
/// Longest finished-task result kept and told to the model, in characters.
#define AI_API_BORG_MAX_RESULT_LENGTH 400

// Tool input and output limits
/// How far the cyborg can see things to name them, in tiles.
#define AI_API_BORG_VIEW_RANGE 7
/// Most visible things named, nearest first.
#define AI_API_BORG_MAX_VISIBLE 120
/// Longest name, destination or item accepted from the model.
#define AI_API_BORG_MAX_QUERY_LENGTH 80
/// Most candidates listed in an ambiguous-name error.
#define AI_API_BORG_MAX_CANDIDATES 10
/// Most module items listed by the status tool.
#define AI_API_BORG_MAX_LISTED_MODULES 30
/// Destination keyword for the turf the connected AI's eye is on.
#define AI_API_BORG_DEST_AI_EYE "ai_eye"
/// How far from the AI's eye turf a free tile is looked for, in tiles.
#define AI_API_BORG_EYE_SEARCH_RANGE 2
/// Most names of nearby things listed when a name matches nothing.
#define AI_API_BORG_MAX_SUGGESTIONS 6
/// Why a cyborg with an empty battery cannot do anything, and what to do about it.
#define AI_API_BORG_NO_CHARGE_TEXT "You are out of charge, so you cannot use any tool, not even cyborg_recharge. Someone else must recharge you or carry you to a recharging station, so wait for help and ask your AI on AI Private."
/// Number of module slots a cyborg holds items in.
#define AI_API_BORG_SLOT_COUNT 3
