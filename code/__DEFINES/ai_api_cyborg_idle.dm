// Defines for keeping Claude cyborgs busy: idle reports to the AI, self-directed work and the model choice.

/// A cyborg with no task for this long is reported once to its AI, who should give it a job.
#define AI_API_CYBORG_IDLE_REPORT_TIME (90 SECONDS)
/// A cyborg that has had no order for this long, and is idle, is told to find useful work itself.
#define AI_API_CYBORG_SELF_DIRECT_TIME (3 MINUTES)
/// A Default cyborg that is still without a model this long after it asked what is needed picks one itself.
#define AI_API_CYBORG_MODEL_CHOICE_TIME (90 SECONDS)

/// Most cyborgs described in the AI's state block.
#define AI_API_CYBORG_STATE_MAX_LISTED 8
/// Longest task text per cyborg in the AI's state block.
#define AI_API_CYBORG_STATE_MAX_TASK_LENGTH 50
/// Health at or above this percent is not worth mentioning in the AI's state block.
#define AI_API_CYBORG_STATE_HEALTHY_PERCENT 90

/// The models a Default cyborg picks, in order of need: the first one no other cyborg has.
#define AI_API_CYBORG_MODEL_PRIORITY list("Engineering", "Medical", "Janitor", "Service", "Miner", "Standard")

/// Shown in a cyborg's state while it still has the Default model.
#define AI_API_CYBORG_DEFAULT_MODEL_TEXT "Model: Default (no tools). Ask what module is needed, then choose with cyborg_choose_model."
/// Said to the AI's brain when no cyborg has ever had an order and one is idle.
#define AI_API_CYBORG_NUDGE_TEXT "Idle cyborgs: give them work."
/// Event for a cyborg that has had no orders for a while.
#define AI_API_CYBORG_SELF_DIRECT_EVENT "You have had no orders for a while. Take an open station need (cyborg_take_need) or find useful work for your model (read skill borg_idle_work), and say what you are doing on binary. Any order from your AI replaces it."
/// Event that tells a Default cyborg to ask before it chooses. The %s is filled with the models that exist.
#define AI_API_CYBORG_ASK_MODEL_EVENT "You have no model. Before you choose, ask which module is needed: say it on Binary to your AI (if you have one) and on Common so crew can answer. %s"
