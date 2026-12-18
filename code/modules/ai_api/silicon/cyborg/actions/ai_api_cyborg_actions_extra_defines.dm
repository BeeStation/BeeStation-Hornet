// Defines of the combat, work and utility cyborg tasks (silicon/cyborg/actions)

// Blackboard keys of /datum/ai_controller/ai_api_cyborg
/// The creature or object the cyborg is chasing and hitting.
#define BB_API_BORG_ENGAGE_TARGET "ai_api_borg_engage_target"
/// The creature or object the cyborg is shooting at.
#define BB_API_BORG_FIRE_TARGET "ai_api_borg_fire_target"
/// The thing the cyborg is working on now in a use-on-all task.
#define BB_API_BORG_USE_ALL_TARGET "ai_api_borg_use_all_target"
/// The thing the cyborg is walking up to, to pull it.
#define BB_API_BORG_PULL_TARGET "ai_api_borg_pull_target"
/// The tile the cyborg is running to.
#define BB_API_BORG_FLEE_TARGET "ai_api_borg_flee_target"
/// The recharging station the cyborg is walking to.
#define BB_API_BORG_RECHARGE_TARGET "ai_api_borg_recharge_target"
/// The tile the cyborg is waiting on.
#define BB_API_BORG_WAIT_TARGET "ai_api_borg_wait_target"
/// World time at which a wait ends.
#define BB_API_BORG_WAIT_UNTIL "ai_api_borg_wait_until"

// Task kinds
#define AI_API_BORG_TASK_ENGAGE "engage"
#define AI_API_BORG_TASK_FIRE_AT "fire_at"
#define AI_API_BORG_TASK_USE_ALL "use_all"
#define AI_API_BORG_TASK_PULL "pull"
#define AI_API_BORG_TASK_FLEE "flee"
#define AI_API_BORG_TASK_RECHARGE "recharge"
#define AI_API_BORG_TASK_WAIT "wait"
/// Every task kind, for clearing their targets.
#define AI_API_BORG_ALL_TASK_KINDS list(AI_API_BORG_TASK_MOVE, AI_API_BORG_TASK_FOLLOW, AI_API_BORG_TASK_USE, AI_API_BORG_TASK_ENGAGE, AI_API_BORG_TASK_FIRE_AT, AI_API_BORG_TASK_USE_ALL, AI_API_BORG_TASK_PULL, AI_API_BORG_TASK_FLEE, AI_API_BORG_TASK_RECHARGE, AI_API_BORG_TASK_WAIT)

// Timeouts
/// Engaging or shooting gives up after this long.
#define AI_API_BORG_COMBAT_TIMEOUT (1 MINUTES)
/// A target out of sight for this long is lost.
#define AI_API_BORG_CHASE_LOST_GRACE (5 SECONDS)
/// Working through a list of things gives up after this long.
#define AI_API_BORG_USE_ALL_TIMEOUT (3 MINUTES)
/// Walking up to something to pull it gives up after this long.
#define AI_API_BORG_PULL_TIMEOUT (1 MINUTES)
/// Running away gives up after this long.
#define AI_API_BORG_FLEE_TIMEOUT (30 SECONDS)
/// Walking to a recharging station gives up after this long.
#define AI_API_BORG_RECHARGE_TIMEOUT (3 MINUTES)
/// Extra time a wait task is allowed beyond its length, for walking back to its spot.
#define AI_API_BORG_WAIT_SLACK (5 SECONDS)

// Limits
/// How near a shooter tries to be to its target, in tiles.
#define AI_API_BORG_FIRE_DISTANCE 5
/// Most things worked through by one use-on-all task.
#define AI_API_BORG_USE_ALL_MAX 15
/// How far away from the threat a fleeing cyborg wants to end up, in tiles.
#define AI_API_BORG_FLEE_DISTANCE 10
/// How far around itself a fleeing cyborg looks for somewhere to go, in tiles.
#define AI_API_BORG_FLEE_SEARCH_RANGE 16
/// Most refuge tiles checked for a path.
#define AI_API_BORG_FLEE_MAX_PATH_CHECKS 3
/// Longest path to a refuge tile, in steps.
#define AI_API_BORG_FLEE_PATH_LENGTH 40
/// Longest wait, in seconds.
#define AI_API_BORG_WAIT_MAX_SECONDS 120

// Use-on-all progress
/// Waiting to start working on the current thing.
#define AI_API_BORG_USE_ALL_READY 0
/// The click on the current thing is running.
#define AI_API_BORG_USE_ALL_ACTING 1
/// The click on the current thing has finished.
#define AI_API_BORG_USE_ALL_ACTED 2

/// Added to the description of the tools that hurt or stop a creature.
#define AI_API_BORG_HARM_WARNING " Use only when your laws allow you to harm or stop the target."
