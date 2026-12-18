// Defines for the tools that click, press HUD buttons and use verbs as the Claude-API-controlled AI.

/// How far from the eye, in tiles, a machine can be for the AI to click it.
#define AI_API_CONTROL_RANGE AI_API_AWARE_LOOK_MAX_RANGE
/// Ticks the AI must wait between two clicks, as in the AI's own click handler.
#define AI_API_CONTROL_CLICK_DELAY 1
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
#define AI_API_DOOR_EMERGENCY "toggle_emergency_access"
#define AI_API_DOOR_LIGHTS "toggle_lights"

// Modes of the AI's sensor augmentation button, which has only two states.
#define AI_API_SENSORS_ON "on"
#define AI_API_SENSORS_OFF "off"
