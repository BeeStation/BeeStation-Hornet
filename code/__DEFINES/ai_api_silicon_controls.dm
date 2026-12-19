// Defines for the tools that click, press HUD buttons and use verbs as the Claude-API-controlled AI.

/// How far from the eye, in tiles, a machine can be for the AI to click it.
#define AI_API_CONTROL_RANGE AI_API_AWARE_LOOK_MAX_RANGE
/// How far from the eye, in tiles, a target counts as already in the eye's view, so nothing moves the eye for it.
#define AI_API_EYE_VIEW_RANGE AI_API_AWARE_LOOK_MAX_RANGE
/// Control actions one silicon may make per AI_API_CONTROL_BUDGET_WINDOW: about what a player clicks, so a batch of bolts all work.
#define AI_API_CONTROL_BUDGET 20
/// Length of the control action budget window.
#define AI_API_CONTROL_BUDGET_WINDOW (5 SECONDS)
/// Most doors one door_control call may name.
#define AI_API_DOOR_MAX_BATCH 12
/// Longest shuttle call reason, in characters.
#define AI_API_CONTROL_MAX_REASON_LENGTH 200
/// Most photos shown by list_photos.
#define AI_API_CONTROL_MAX_LISTED_PHOTOS 8
/// Longest photo description given to the model, in characters.
#define AI_API_CONTROL_MAX_PHOTO_TEXT 400

// Actions of door_control.
#define AI_API_DOOR_OPEN "open"
#define AI_API_DOOR_CLOSE "close"
#define AI_API_DOOR_BOLT "bolt"
#define AI_API_DOOR_UNBOLT "unbolt"
#define AI_API_DOOR_ELECTRIFY "electrify"
#define AI_API_DOOR_UNELECTRIFY "unelectrify"
#define AI_API_DOOR_SHOCK_TIMED "shock_timed"
#define AI_API_DOOR_EMERGENCY "toggle_emergency_access"
#define AI_API_DOOR_LIGHTS "toggle_lights"
/// The airlock interface action that shocks it for a short time.
#define AI_API_DOOR_SHOCK_UI_ACTION "shock-temp"

// Modes of the AI's sensor augmentation button, which has only two states.
#define AI_API_SENSORS_ON "on"
#define AI_API_SENSORS_OFF "off"

// Click kinds of ai_click, as the AI's own modifier clicks.
#define AI_API_CLICK_PLAIN "click"
#define AI_API_CLICK_SHIFT "shift"
#define AI_API_CLICK_CTRL "ctrl"
#define AI_API_CLICK_ALT "alt"
#define AI_API_CLICK_CTRL_SHIFT "ctrl_shift"
/// Longest changed value shown in a click result, in characters.
#define AI_API_CLICK_MAX_VALUE_LENGTH 40

// Actions of turret_control.
#define AI_API_TURRET_ON "on"
#define AI_API_TURRET_OFF "off"
#define AI_API_TURRET_LETHAL "lethal"
#define AI_API_TURRET_STUN "stun"
/// Most turrets listed in a turret_control result.
#define AI_API_TURRET_MAX_LISTED 12
/// Interface actions of the turret control panel's tgui window.
#define AI_API_TURRET_UI_POWER "power"
#define AI_API_TURRET_UI_MODE "mode"
/// Most out-of-view machines an error names when a control is not in view.
#define AI_API_CONTROL_MAX_UNSEEN_LISTED 3
