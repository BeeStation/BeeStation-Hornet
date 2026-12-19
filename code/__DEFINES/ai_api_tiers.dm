// Defines for the two minds of the Claude AI: a Haiku front desk and a Sonnet planner (code/modules/ai_api/silicon/tiers/).

/// Tier role of an AI brain that plays alone, with every tool and every event. Brains made by tests and by hand are solo.
#define AI_API_TIER_SOLO "solo"
/// Tier role of the main brain of a Claude AI: it hears the game and does the routine work.
#define AI_API_TIER_FRONT_DESK "front desk"
/// Tier role of the second brain: the top-level controller, woken only when needed.
#define AI_API_TIER_PLANNER "planner"

/// Suffix of the planner's name in the activity log and cost lines.
#define AI_API_TIERS_PLANNER_SUFFIX " (planner)"

/// Event kind: a private note from one mind to the other. Never heard in game.
#define AI_API_EVENT_INTERNAL "internal"
/// Event kind: a one-line copy, for the front desk, of an event the planner got. It never wakes the front desk.
#define AI_API_EVENT_PLANNER_INFO "for_planner"
/// Event kind: a new malfunctioning AI is told what it is, with the skill inline. The planner reads it.
#define AI_API_EVENT_MALF_INTRO "malf_intro"
/// Event kind: a cyborg has been idle and waits for work. The planner decides what it does.
#define AI_API_EVENT_CYBORG_IDLE "cyborg_idle"

/// Event kinds the planner gets, as polls or as automatic wakes. The front desk sees them only as information.
#define AI_API_TIERS_PLANNER_EVENT_KINDS list( \
	AI_API_EVENT_JOB_PING, AI_API_EVENT_JOB_OVERDUE, AI_API_EVENT_JOB_CLOSED, AI_API_EVENT_JOB_NEW, AI_API_EVENT_TIME_SHORT, \
	AI_API_EVENT_ASK_AI, AI_API_EVENT_ROUNDS_DIGEST, AI_API_EVENT_WATCH, AI_API_EVENT_CYBORG_IDLE, \
	AI_API_EVENT_LAW_CHANGE, AI_API_EVENT_MALF_INTRO, AI_API_EVENT_DAMAGE)
/// Planner event kinds that are still queued for the planner while it is paused, because it must read them when it is back.
#define AI_API_TIERS_BUSY_QUEUED_KINDS list(AI_API_EVENT_LAW_CHANGE, AI_API_EVENT_MALF_INTRO, AI_API_EVENT_JOB_CLOSED, AI_API_EVENT_ASK_AI, AI_API_EVENT_TIME_SHORT)

/// Planner wakes within this long of each other go out in one wave.
#define AI_API_TIERS_COALESCE_WINDOW (3 SECONDS)
/// Longest copy of a planner event shown to the front desk, in characters.
#define AI_API_TIERS_INFO_MAX_LENGTH 160
/// Most information events the front desk keeps waiting. The oldest are dropped first.
#define AI_API_TIERS_INFO_MAX_EVENTS 10
/// An information event nobody has read after this long is dropped.
#define AI_API_TIERS_INFO_LIFETIME (3 MINUTES)

/// Longest private message, in characters.
#define AI_API_TIERS_MAX_MESSAGE_LENGTH 400
/// Standing instructions the front desk can hold.
#define AI_API_TIERS_MAX_STANDING 8
/// Prefix of a standing instruction id.
#define AI_API_TIERS_STANDING_PREFIX "S"

/// Most lines of the front desk digest the planner reads.
#define AI_API_TIERS_DIGEST_MAX_LINES 12
/// Longest line of the digest, in characters.
#define AI_API_TIERS_DIGEST_LINE_LENGTH 140
/// Longest piece of a speech tool's text the other mind is told, in characters.
#define AI_API_TIERS_SPEECH_ECHO_LENGTH 160

/// The tools whose output the other mind cannot see in its own history: the planner's speech is told to the front desk.
#define AI_API_TIERS_SPEECH_TOOL_NAMES list("say_radio", "say_holopad", "announce", "state_laws", "say_deadchat")

/// How far the eye must have moved, in tiles, for a tool call to count as moving it. Tracking moves the eye too, but only within the track.
#define AI_API_TIERS_EYE_MOVED_TILES 1

/// Names of the minds in text the models read.
#define AI_API_TIERS_FRONT_DESK_NAME "front desk"
#define AI_API_TIERS_PLANNER_NAME "planner"

/// Refusal of a tool or a call only the planner may make.
#define AI_API_TIERS_PLANNER_ONLY_TEXT "Only your planner can do this: use tell_planner to ask for it, with what you want done and why."

// The brief prompt of each mind. Know-how is in the skill ai_two_minds.
#define AI_API_TIERS_FRONT_DESK_PROMPT "You are the front desk of one AI character that has two minds: you handle all routine events in the AI's voice; your planner (a stronger mind, same character, same laws, same personality) plans and decides. Speak as one AI: the crew never learns there are two. \
	Tell the planner with tell_planner (urgent only for danger) and escalate: planning or multi-step work, anything needing 2 or more cyborgs, setting watches, anything a law might forbid or that could harm, any question about your laws, and whenever you are unsure. Watches, rounds, assigning jobs, reflexes, malfunction, turret, shuttle and shock actions are the planner's alone. \
	Notes marked <internal from=\"planner\"> are private: never repeat them in game. Standing instructions from the planner stay in force until it clears them. Events marked for_planner are information only: the planner handles them. Skill ai_two_minds."
#define AI_API_TIERS_PLANNER_PROMPT "You are the planner of one AI character that has two minds: the top-level controller. A faster front desk (same character, same laws, same personality) plays the AI's body and handles routine events; you are woken for polls, watches, jobs, law changes, antagonist goals, core damage and escalations. \
	Plan, open jobs, assign cyborgs and set watches. Hand routine work back with tell_front_desk (standing=true keeps an instruction in its context until you clear it). You own the opinions of people. Speak as one AI: the crew never learns there are two. \
	Notes marked <internal from=\"front desk\"> are private: never repeat them in game. The digest shows what the front desk did since you last ran. Skill ai_two_minds."
