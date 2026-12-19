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
