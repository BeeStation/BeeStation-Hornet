// Limits, wording and event kinds of jobs (code/modules/ai_api/knowledge/jobs/).

/// Event kind: a job went unanswered for AI_API_JOB_ESCALATE_AFTER pings. Normal priority.
#define AI_API_EVENT_JOB_OVERDUE "job_overdue"
/// Event kind: a job an AI handed out was completed or failed, or the game closed a job. Normal priority.
#define AI_API_EVENT_JOB_CLOSED "job_closed"
/// Event kind: a job was opened for the brain by the game, for an objective. Normal priority.
#define AI_API_EVENT_JOB_NEW "job_new"
/// Event kind: the shuttle was called or the round ran long. Normal priority.
#define AI_API_EVENT_TIME_SHORT "time_short"
/// Event kind: a cyborg asks its AI for help. Normal priority.
#define AI_API_EVENT_ASK_AI "ask_ai"

/// Seconds between passes of the job timer.
#define AI_API_JOB_TICK (10 SECONDS)
/// Ticks between two runs of a game check, unless the check asks for longer.
#define AI_API_JOB_GAME_CHECK_INTERVAL (30 SECONDS)
/// Ticks between two runs of the supermatter checklist, which walks the whole engine.
#define AI_API_JOB_SUPERMATTER_CHECK_INTERVAL (2 MINUTES)

/// A game check result: not met yet.
#define AI_API_CHECK_PENDING 0
/// A game check result: met.
#define AI_API_CHECK_MET 1
/// A game check result: what it watches is gone, so it can never be met.
#define AI_API_CHECK_GONE 2
/// The most open jobs one brain can hold.
#define AI_API_JOB_MAX_OPEN 12
/// Pings without progress after which a ping becomes normal priority.
#define AI_API_JOB_ESCALATE_AFTER 3
/// The shortest check_every, in seconds.
#define AI_API_JOB_MIN_CHECK_SECONDS 30
/// The longest check_every, in seconds.
#define AI_API_JOB_MAX_CHECK_SECONDS 1800
/// The default check_every, in seconds.
#define AI_API_JOB_DEFAULT_CHECK_SECONDS 180
/// The shortest snooze, in seconds.
#define AI_API_JOB_MIN_SNOOZE_SECONDS 30
/// The longest snooze, in seconds.
#define AI_API_JOB_MAX_SNOOZE_SECONDS 1800
/// The most steps a job can have.
#define AI_API_JOB_MAX_STEPS 10
/// Longest goal, done_when or step, in characters.
#define AI_API_JOB_MAX_TEXT 160
/// Longest note, result or reason, in characters.
#define AI_API_JOB_MAX_NOTE 200
/// Longest target of a game check, in characters.
#define AI_API_JOB_MAX_TARGET 60
/// Progress notes a job keeps.
#define AI_API_JOB_MAX_NOTES 3
/// Closed jobs a brain's list remembers, for the list action.
#define AI_API_JOB_MAX_CLOSED 5

/// Expected round length, in tenths of a second.
#define AI_API_ROUND_EXPECTED_LENGTH (2 HOURS)
/// Round time after which the round counts as running out.
#define AI_API_ROUND_LATE_TIME (90 MINUTES)
/// The jobs of a cyborg an AI assigned are told this on every ping.
#define AI_API_JOB_ASSIGNED_ADVICE "If you can't do all of it, do as much as you can, or whatever makes it more likely to finish. Only if you're completely stuck, call ask_ai(reason)."
/// Added to the event of a job opened for an objective.
#define AI_API_JOB_PLANNING_PROMPT "Plan it: call job progress with steps (up to 10) that break it down, then do the first. If you are not ready, job snooze it. The game checks the objective itself."

/// Job actions of the job tool.
#define AI_API_JOB_ACTION_START "start"
#define AI_API_JOB_ACTION_PROGRESS "progress"
#define AI_API_JOB_ACTION_COMPLETE "complete"
#define AI_API_JOB_ACTION_FAIL "fail"
#define AI_API_JOB_ACTION_SNOOZE "snooze"
#define AI_API_JOB_ACTION_LIST "list"

/// Game checks a job can carry as its done_when.
#define AI_API_JOB_CHECK_SLEEPER "person_in_sleeper"
#define AI_API_JOB_CHECK_HEALTH "person_health_above"
#define AI_API_JOB_CHECK_POWER "area_powered"
#define AI_API_JOB_CHECK_BOLTED "door_bolted"
#define AI_API_JOB_CHECK_SUPERMATTER "supermatter_checklist_done"

/// How a closed job ended.
#define AI_API_JOB_OPEN "open"
#define AI_API_JOB_COMPLETED "completed"
#define AI_API_JOB_FAILED "failed"

/// The most names an error about a check lists.
#define AI_API_JOB_MAX_LISTED_NAMES 5
/// The lowest percent person_health_above accepts.
#define AI_API_JOB_MIN_HEALTH_PERCENT 1
/// The highest percent person_health_above accepts.
#define AI_API_JOB_MAX_HEALTH_PERCENT 99

/// done_when of a job opened for an objective.
#define AI_API_OBJECTIVE_DONE_WHEN "The game reads the objective complete (it checks by itself)."
/// check_every of a job opened for an objective, in seconds.
#define AI_API_OBJECTIVE_CHECK_SECONDS 300
