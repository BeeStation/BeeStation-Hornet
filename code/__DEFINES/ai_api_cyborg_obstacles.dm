/// Route search flag: ignore structures that stop robots (plastic flaps). Used to find out which of them blocks the way.
#define AI_API_BORG_ROUTE_IGNORE_OBSTACLES (1<<5)

/// How long a tile the cyborg marked as blocked stays avoided when it gives no time, in seconds.
#define AI_API_BORG_MARK_DEFAULT_SECONDS 120
/// The longest a mark may last, in seconds.
#define AI_API_BORG_MARK_MAX_SECONDS 600
/// Most marks a cyborg may hold at once.
#define AI_API_BORG_MARK_MAX_COUNT 12
/// The tile text that clears every mark (with seconds 0).
#define AI_API_BORG_MARK_ALL "all"

// The stages of a route job (/datum/ai_api_work/cyborg_route).
/// Checking the start and the goal, and beginning the walking search.
#define AI_API_BORG_JOB_START 1
/// Searching the way from the start to the goal.
#define AI_API_BORG_JOB_MAIN 2
/// Trying the transit tube rides one search at a time.
#define AI_API_BORG_JOB_TUBES 3
/// Searching as if nothing could stop the cyborg, to find what does.
#define AI_API_BORG_JOB_IDEAL 4
