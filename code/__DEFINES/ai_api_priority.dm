// Event priorities, active listeners, waves and held (fire-and-forget) tool results.

/// The model must hear it at once: damage, mentions, law changes, reflexes, staff messages and tool results that carry information.
#define AI_API_PRIORITY_URGENT 1
/// Goes out after the normal gather window (AI_API_EVENT_GATHER_WINDOW).
#define AI_API_PRIORITY_NORMAL 2
/// Goes out with the next poll, at most AI_API_LOW_POLL_INTERVAL after it was queued, or with any request that is sent anyway.
#define AI_API_PRIORITY_LOW 3

/// How long a low priority event waits before it is sent on its own.
#define AI_API_LOW_POLL_INTERVAL (10 SECONDS)
/// Longest time no-info tool results are held back before they are sent.
#define AI_API_FIRE_AND_FORGET_MAX_HOLD (10 SECONDS)

/// Job pings, the polls of the job system. Low priority unless the job system says otherwise.
#define AI_API_EVENT_JOB_PING "job_ping"
/// The rounds digest kind (AI_API_EVENT_ROUNDS_DIGEST) is defined in ai_api_rounds.dm and is low priority through AI_API_LOW_EVENT_KINDS.

/// Event kinds that are urgent by default. A brain may override get_event_priority() to add more.
#define AI_API_URGENT_EVENT_KINDS list(AI_API_EVENT_DAMAGE, AI_API_EVENT_LAW_CHANGE, AI_API_EVENT_REFLEX, AI_API_EVENT_STAFF, AI_API_EVENT_TOOL_DONE)
/// Event kinds that are low priority by default.
#define AI_API_LOW_EVENT_KINDS list(AI_API_EVENT_JOB_PING, AI_API_EVENT_ROUNDS_DIGEST, AI_API_EVENT_FEEDBACK)

/// Tools whose successful result tells the model nothing new, so it is held and sent with the next wave. Other tools set fire_and_forget instead.
#define AI_API_NO_INFO_TOOL_NAMES list("say_radio", "say_aloud", "set_reminder", "door_control")

/// How long someone the AI talked to, or who mentioned it, counts as an active listener.
#define AI_API_LISTENER_DURATION (3 MINUTES)
/// Most active listeners a brain keeps.
#define AI_API_MAX_LISTENERS 20
/// Longest listener name.
#define AI_API_MAX_LISTENER_NAME_LENGTH 60
/// Tool that lists, adds and drops active listeners.
#define AI_API_LISTENERS_ACTIONS list("add", "drop", "list")

/// The target of a Binary line that is for every silicon.
#define AI_API_BINARY_TARGET_ALL "all"
