// Actions of the sleeper tool. Leaving the action out only reads the sleeper.
#define AI_API_SLEEPER_INJECT "inject"
#define AI_API_SLEEPER_DOOR "door"
#define AI_API_SLEEPER_EJECT "eject"
#define AI_API_SLEEPER_LOAD "load"

/// Longest chemical name or sleeper name the sleeper tool accepts, in characters.
#define AI_API_SLEEPER_MAX_QUERY_LENGTH 80
/// Most reagents shown for a vial or an occupant, so a result stays short.
#define AI_API_SLEEPER_MAX_REAGENTS 6
/// Damage a main-damage line must reach to be listed, in health points.
#define AI_API_SLEEPER_DAMAGE_SHOWN 5

// The sleeper's own ui_act action names and parameter.
#define AI_API_SLEEPER_UI_INJECT "inject"
#define AI_API_SLEEPER_UI_DOOR "door"
#define AI_API_SLEEPER_UI_EJECT "eject"
#define AI_API_SLEEPER_UI_CHEM "chem"
