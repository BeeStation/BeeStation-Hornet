// Attack missions: an AI sends cyborgs after a person (code/modules/ai_api/silicon/missions/).

/// Mission rules: subdue the target and hold them down.
#define AI_API_MISSION_RULE_STUN "stun"
/// Mission rules: subdue the target and drag them to a delivery point.
#define AI_API_MISSION_RULE_DELIVER "deliver"
/// Mission rules: kill the target. Only this rule lets a cyborg use until=dead.
#define AI_API_MISSION_RULE_KILL "kill"
/// Every mission rule.
#define AI_API_MISSION_RULES list(AI_API_MISSION_RULE_STUN, AI_API_MISSION_RULE_DELIVER, AI_API_MISSION_RULE_KILL)

/// Event kind: the position of a mission's target, sent to its cyborgs. Normal priority.
#define AI_API_EVENT_MISSION_TARGET "mission_target"

/// Value of until for cyborg_engage and cyborg_fire_at: stop when the target is down (the default).
#define AI_API_UNTIL_DOWN "down"
/// Value of until for cyborg_engage and cyborg_fire_at: keep going until the target is dead. Needs a kill mission.
#define AI_API_UNTIL_DEAD "dead"
/// The values of until.
#define AI_API_UNTIL_OPTIONS list(AI_API_UNTIL_DOWN, AI_API_UNTIL_DEAD)

/// Seconds between passes of the mission timer.
#define AI_API_MISSION_TICK (3 SECONDS)
/// The fewest ticks of world.time between two position messages to one cyborg.
#define AI_API_MISSION_FEED_GAP (6 SECONDS)
/// Tiles the target must move from the last sent position before it is sent again, if the area is the same.
#define AI_API_MISSION_FEED_MIN_MOVE 4
/// Tiles from the target within which a cyborg counts as holding a downed target.
#define AI_API_MISSION_HOLD_DISTANCE 2
/// Tiles from the delivery point within which the target counts as delivered.
#define AI_API_MISSION_DELIVER_DISTANCE 1
/// Missions one AI can have running at once.
#define AI_API_MISSION_MAX_ACTIVE 2
/// The most cyborgs one mission takes.
#define AI_API_MISSION_MAX_CYBORGS 4
/// The shortest mission, in minutes.
#define AI_API_MISSION_MIN_MINUTES 1
/// The longest mission, in minutes.
#define AI_API_MISSION_MAX_MINUTES 30
/// The length of a mission when expires_minutes is not given, in minutes.
#define AI_API_MISSION_DEFAULT_MINUTES 10
/// Seconds between the pings of a mission job. The mission closes its jobs itself.
#define AI_API_MISSION_JOB_CHECK_SECONDS 120
/// Longest text of a delivery point, in characters.
#define AI_API_MISSION_MAX_DELIVERY_LENGTH 60

/// What the AI is told when a mission has no cyborg left to send.
#define AI_API_MISSION_NO_CYBORGS_TEXT "Mission not started: no cyborg would take it."
/// Sentence of the rules of engagement for a stun mission.
#define AI_API_MISSION_STUN_RULES "Rules: subdue %target and hold them down. Stun or cuff them (cyborg_engage or cyborg_fire_at on a stun setting), then cyborg_keep_down. Do NOT kill them: until=dead is refused."
/// Sentence of the rules of engagement for a deliver mission.
#define AI_API_MISSION_DELIVER_RULES "Rules: subdue %target, then cyborg_drag_to them to %place. Do NOT kill them: until=dead is refused."
/// Sentence of the rules of engagement for a kill mission.
#define AI_API_MISSION_KILL_RULES "Rules: kill %target. Your AI authorises it: use cyborg_engage or cyborg_fire_at with until=dead, on a lethal setting, until they are dead. Harm nobody else."
