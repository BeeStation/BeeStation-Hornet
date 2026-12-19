// Defines for reflexes: instant, event-driven responses of a silicon that the model can switch off.

/// Kind of the event a fired reflex queues. It is urgent, so it must be listed in ai_api_event/is_urgent().
#define AI_API_EVENT_REFLEX "reflex"

/// Which brains a reflex belongs to.
#define AI_API_REFLEX_AUDIENCE_AI "ai"
#define AI_API_REFLEX_AUDIENCE_CYBORG "cyborg"

/// Shortest time between two firings of one reflex, so a burst of hits is one response and one event.
#define AI_API_REFLEX_COOLDOWN (15 SECONDS)
/// A damage signal counts as an attack when a mob's attack was seen this recently.
#define AI_API_REFLEX_ATTACK_WINDOW (1 SECONDS)
/// Battery percentage under which on_low_cell fires.
#define AI_API_REFLEX_LOW_CELL_PERCENT 15
/// Battery percentage the cell must rise above before on_low_cell can fire again.
#define AI_API_REFLEX_CELL_REARM_PERCENT 30
/// Most airlocks one core reflex acts on.
#define AI_API_REFLEX_MAX_DOORS 24
/// Core health percentage core_low_shunt uses when the model gives none.
#define AI_API_REFLEX_DEFAULT_SHUNT_PERCENT 40
/// Longest preferred APC area name the tool accepts.
#define AI_API_REFLEX_MAX_NAME_LENGTH 60

/// The responses a reflex may be set to, for the tool schema.
#define AI_API_REFLEX_RESPONSES list("flee", "fight_back", "hold", "none", "recharge", "resist", "stop", "step_away", "bolt", "lockdown", "shunt")
/// The actions of the reflexes tool.
#define AI_API_REFLEX_ACTIONS list("list", "set")

/// Tells the model to check its reflexes against its laws. Appended to law change events and the attach event.
#define AI_API_REFLEX_CHECK_TEXT "Check your reflexes against your laws (tool reflexes, skill silicon_reflexes) and set them to fit."

/// Sent by a cyborg that a flash overwhelmed. Sent from /mob/living/silicon/robot/flash_act, which carries a one-line core edit for it.
#define COMSIG_AI_API_SILICON_FLASHED "ai_api_silicon_flashed"
