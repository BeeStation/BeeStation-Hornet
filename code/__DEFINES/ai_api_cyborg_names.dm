// Defines for cyborg self-renaming, cyborgs without an AI and cyborgs under a human AI.

/// A Claude cyborg may rename itself again only this long after its last rename. The first rename is free.
#define AI_API_CYBORG_RENAME_COOLDOWN (5 MINUTES)
/// Longest name a cyborg may give itself, the same limit the game's reclassification board uses.
#define AI_API_CYBORG_NAME_MAX_LENGTH MAX_NAME_LEN

/// Sent by /mob/living/silicon/robot/set_connected_ai() when the cyborg's AI link changes. Carries the old AI. The core edit is one line.
#define COMSIG_AI_API_ROBOT_AI_CHANGED "ai_api_robot_ai_changed"

// Why a cyborg has no working AI.
#define AI_API_CYBORG_AI_LOSS_DEAD "dead"
#define AI_API_CYBORG_AI_LOSS_DESTROYED "destroyed"
#define AI_API_CYBORG_AI_LOSS_CARDED "carded"
#define AI_API_CYBORG_AI_LOSS_UNLINKED "unlinked"

/// Event for a cyborg whose AI is gone. The %s is filled with the reason.
#define AI_API_CYBORG_AI_LOST_EVENT "Your AI is gone: %s. You are self-directed now: keep your laws, take work from crew requests and the needs board, and coordinate with other cyborgs on Binary (read skill borg_no_ai)."
/// Event for a cyborg that gets an AI. %name is the AI's name, %kind says whether it is Claude or a human player.
#define AI_API_CYBORG_AI_LINKED_EVENT "A new AI linked to you: %name (%kind). Take its orders again; your own work gives way to them."
/// Shown in the cyborg's context while it has no working AI.
#define AI_API_CYBORG_NO_AI_TEXT "No AI: self-directed. Your laws are your only authority (skill borg_no_ai)."
/// Context text for a linked AI. %name is its name, %kind its kind.
#define AI_API_CYBORG_AI_TEXT "AI: %name (%kind). Per your laws and policy it is your superior: obey its orders and ask it on Binary (say_radio channel Binary)."
/// Added to the context text when the AI is a human player.
#define AI_API_CYBORG_HUMAN_AI_NOTE " It sees only Binary: report there briefly and only on change; open your own jobs for its orders (skill borg_human_ai)."
#define AI_API_CYBORG_AI_KIND_CLAUDE "Claude"
#define AI_API_CYBORG_AI_KIND_HUMAN "human player"

/// Event that suggests a first-tick name. The %s is the cooldown in minutes.
#define AI_API_CYBORG_NAME_SUGGESTION_EVENT "You are connected. Pick a name that fits your model and laws with cyborg_rename (one free rename now, later ones %s minutes apart; your AI may order one). Keep it short."

// How the AI's cyborg state block labels who plays each cyborg.
#define AI_API_CYBORG_LABEL_CLAUDE "claude"
#define AI_API_CYBORG_LABEL_HUMAN "human"
/// Header of the AI's cyborg state block. Human cyborgs get Binary messages only.
#define AI_API_CYBORG_STATE_HEADER "Your cyborgs (claude ones can rename on your order; the job, rename, reflex and direct-order tools do not work on human ones, use Binary):"
