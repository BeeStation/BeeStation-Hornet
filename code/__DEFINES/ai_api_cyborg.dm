// Defines for the Claude-API-controlled cyborg (/datum/ai_api_brain/cyborg).

/// Setting name used by set_setting() for the model that cyborg brains use.
#define AI_API_SETTING_CYBORG_MODEL "cyborg_model"

/// Non-radio speech is only passed to a cyborg brain when the speaker is within this many tiles.
#define AI_API_CYBORG_NEARBY_RANGE 4
/// Words that address every cyborg on AI Private, matched case-insensitively.
#define AI_API_CYBORG_BROADCAST_ADDRESSES list("all cyborgs", "all units")
/// Shortest word of a cyborg's name that counts as addressing it, and only when no other cyborg has that word in its name.
#define AI_API_CYBORG_MIN_NAME_PART 3

/// Path of the static system prompt of cyborgs.
#define AI_API_CYBORG_PROMPT_FILE "strings/ai_api/cyborg_system_prompt.txt"

/// Longest list of cyborgs cyborg_list prints.
#define AI_API_CYBORG_MAX_LISTED 30
/// Most active module items named in the context block.
#define AI_API_CYBORG_MAX_CONTEXT_ITEMS 6

/// Event text for a cyborg's own controller notes, kept here so the wording is in one place.
#define AI_API_CYBORG_NO_AI_TEXT "You have no connected AI. Your laws are your only authority."
/// System prompt snippet for the AI that has cyborgs.
#define AI_API_CYBORG_AI_PROMPT "Your cyborgs may be Claude subagents on a cheaper model. Command them on AI Private by name (or \"all cyborgs\"); they will ask you questions there. Use cyborg_list to see them. Keep orders short and specific."

// Who controls a cyborg, as shown by cyborg_list.
#define AI_API_CYBORG_CONTROL_PLAYER "player"
#define AI_API_CYBORG_CONTROL_CLAUDE "Claude"
#define AI_API_CYBORG_CONTROL_NONE "nobody"
