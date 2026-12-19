// Defines for the rounds digest and the station needs board.

/// The digest the AI gets every few minutes. Low priority: it is built in DM and only says what changed.
#define AI_API_EVENT_ROUNDS_DIGEST "rounds_digest"

/// Time between digests unless the AI changes it.
#define AI_API_ROUNDS_DEFAULT_INTERVAL (3 MINUTES)
/// Shortest and longest interval the AI may set, in seconds.
#define AI_API_ROUNDS_MIN_SECONDS 60
#define AI_API_ROUNDS_MAX_SECONDS 900
/// Total damage at which a conscious crew member counts as injured.
#define AI_API_ROUNDS_INJURED_DAMAGE 20
/// Most lines one part of a digest lists.
#define AI_API_ROUNDS_MAX_LISTED 6
/// Integrity change in percentage points that is worth a supermatter line.
#define AI_API_ROUNDS_SM_INTEGRITY_STEP 1
/// Gas temperature change in percent that is worth a supermatter line.
#define AI_API_ROUNDS_SM_TEMPERATURE_PERCENT 5
/// A cyborg idle this long is listed as idle in the digest.
#define AI_API_ROUNDS_IDLE_TIME (60 SECONDS)
/// Alarm types the digest reports.
#define AI_API_ROUNDS_ALARM_TYPES list(ALARM_POWER, ALARM_ATMOS)
/// Longest name or area text in a digest line.
#define AI_API_ROUNDS_MAX_TEXT 40

// Parts of a rounds snapshot.
#define AI_API_ROUNDS_PART_CREW "crew"
#define AI_API_ROUNDS_PART_SM "supermatter"
#define AI_API_ROUNDS_PART_ALARMS "alarms"
#define AI_API_ROUNDS_PART_IDLE "idle"

// Station needs board.

/// Time between rebuilds of the needs board.
#define AI_API_NEEDS_REFRESH_INTERVAL (60 SECONDS)
/// A claim by a cyborg that has been idle this long is released.
#define AI_API_NEEDS_CLAIM_IDLE_GRACE (45 SECONDS)
/// A claim is released after this long whatever happens, so a stuck cyborg cannot hold a need.
#define AI_API_NEEDS_CLAIM_MAX_TIME (6 MINUTES)
/// A need added by another system is dropped after this long unless it names its own lifetime.
#define AI_API_NEEDS_EXTERNAL_LIFETIME (10 MINUTES)
/// Most needs of one kind the scan keeps.
#define AI_API_NEEDS_MAX_PER_KIND 12
/// Most needs on the whole board.
#define AI_API_NEEDS_MAX_TOTAL 60
/// An APC with less charge than this percent is a need.
#define AI_API_NEEDS_APC_LOW_PERCENT 15
/// A window or other structure under this percent of its integrity is a need.
#define AI_API_NEEDS_DAMAGED_PERCENT 50
/// Longest summary text of a need.
#define AI_API_NEEDS_MAX_SUMMARY 120
/// Idle time before a cyborg is offered a need, and the time before it is offered another.
#define AI_API_NEEDS_OFFER_DELAY (20 SECONDS)
#define AI_API_NEEDS_OFFER_REPEAT (90 SECONDS)
/// Needs listed in a cyborg's context.
#define AI_API_NEEDS_CONTEXT_LISTED 3

/// What a cyborg is told when it tries to take a need that only the AI may order. Dangerous work (supermatter setup or startup, engines, venting, plasma) is never a cyborg's own to start.
#define AI_API_NEEDS_ORDER_ONLY_TEXT "is dangerous work that only your AI may order. Do not start it on your own: ask your AI on Binary, or take a different need."

// Hull breaches. A breach is a space turf that touches an open station floor on a cardinal side with nothing blocking air between them.

/// A floor tile beside space that holds less than this pressure (kPa) is leaking, even if it has stopped moving.
#define AI_API_BREACH_MAX_PRESSURE 50
/// Number of "I cannot find it" reports after which a need is dropped for good.
#define AI_API_NEEDS_NOT_FOUND_LIMIT 2
/// A need a cyborg could not find is not offered again for this long.
#define AI_API_NEEDS_NOT_FOUND_SKIP (3 MINUTES)
/// A need dropped because it could not be found is not put back on the board for this long.
#define AI_API_NEEDS_DISMISS_TIME (10 MINUTES)

// Kinds of need.
#define AI_API_NEED_MEDICAL "medical"
#define AI_API_NEED_ENGINEERING "engineering"
#define AI_API_NEED_JANITOR "janitor"
#define AI_API_NEED_HAULING "hauling"
#define AI_API_NEED_REQUEST "request"

/// Models that do each kind of need. An empty list means every model.
#define AI_API_NEED_MODELS_MEDICAL list("Medical")
#define AI_API_NEED_MODELS_ENGINEERING list("Engineering")
#define AI_API_NEED_MODELS_JANITOR list("Janitor")
