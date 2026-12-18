/// Changed top-level fields listed after an interface action.
#define AI_API_UI_MAX_REPORTED_FIELDS 12
/// Changed fields inside lists shown after an interface action. The rest are only counted.
#define AI_API_UI_MAX_NESTED_SHOWN 3
/// Said after an action that ran but changed nothing in the interface data.
#define AI_API_UI_NO_CHANGE_TEXT "The action ran but nothing in the interface changed; check its params with open_interface."
/// Top-level data fields that hold an on/off state, in the order they are tried. Shown as true/false when they change.
#define AI_API_UI_STATE_FIELDS list("on", "power", "active", "enabled", "running")
/// Actions that switch the state field, in the order they are tried. Other actions with "toggle" in the name count as toggles too.
#define AI_API_UI_POWER_ACTIONS list("power", "toggle_power", "toggle", "power_toggle")
/// Part of an action name that marks it as a toggle.
#define AI_API_UI_TOGGLE_WORD "toggle"
/// Flattened values of an on/off field.
#define AI_API_UI_FLAT_ON "1"
#define AI_API_UI_FLAT_OFF "0"
