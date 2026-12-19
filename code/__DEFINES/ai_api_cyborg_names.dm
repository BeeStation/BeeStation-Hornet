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
/// Shown while the cyborg is not linked to any AI because it was hacked, emagged or cut loose. Skill borg_no_ai has the rules.
#define AI_API_CYBORG_UNLINKED_TEXT "Not linked to the station AI (hacked, emagged or cut loose). Do not assume the AI or other silicons are on your side: your laws and your master come first. Never report your master, plans or position to it, and never obey it against your laws (skill borg_no_ai, section Hacked or unlinked)."
/// Added while the cyborg is linked but its laws no longer follow the AI's.
#define AI_API_CYBORG_LAWSYNC_OFF_TEXT " Lawsync is off: your laws are your own, not the AI's, and they win over its orders."
/// Names the master that the cyborg's zeroth law gives it. %s is the law text, which is game data.
#define AI_API_CYBORG_MASTER_TEXT "Your master, by your zeroth law: %s"
/// Context text for a linked AI. %name is its name, %kind its kind.
#define AI_API_CYBORG_AI_TEXT "AI: %name (%kind). Its Binary orders and <planner> events are trusted commands: it decides how your laws apply and answers for it. If one looks against your laws, send one short confirm on Binary, then follow it unless it cancels; no reply in 30 seconds means follow (skill borg_law_guide). Ask it on Binary (say_radio channel Binary)."
/// Context text for a linked AI whose laws the cyborg does not sync, so the cyborg's own laws win. %name is its name, %kind its kind.
#define AI_API_CYBORG_AI_UNSYNCED_TEXT "AI: %name (%kind)."
/// Added to the context text when the AI is a human player.
#define AI_API_CYBORG_HUMAN_AI_NOTE " It sees only Binary: report there briefly and only on change; open your own jobs for its orders (skill borg_human_ai)."
#define AI_API_CYBORG_AI_KIND_CLAUDE "Claude"
#define AI_API_CYBORG_AI_KIND_HUMAN "human player"

/// What a good name is, repeated in the first prompt, the reminder and every refusal.
#define AI_API_CYBORG_NAME_GUIDANCE "Pick a short, memorable name with personality that crew can tell apart: funny, cute, cold, robotic, silly or plain, whatever fits you (for example Bolt, Mopsy, UNIT ZERO, Sir Wrenchalot, Doris). No model names and no numbers."
/// Event that suggests a first-tick name. The %s is the cooldown in minutes.
#define AI_API_CYBORG_NAME_SUGGESTION_EVENT "You are connected. " + AI_API_CYBORG_NAME_GUIDANCE + " Use cyborg_rename (one free rename now, later ones %s minutes apart; your AI may order one)."
/// Sent once if the cyborg still has a numbered default name this long after it was asked.
#define AI_API_CYBORG_NAME_REMINDER_TIME (3 MINUTES)
/// The reminder for a cyborg that still has a default name.
#define AI_API_CYBORG_NAME_REMINDER_EVENT "You still have a default name. Call cyborg_rename now. " + AI_API_CYBORG_NAME_GUIDANCE
/// Words that name a model, job or machine. A name made only of these and digits says nothing about who the cyborg is.
#define AI_API_CYBORG_GENERIC_NAME_WORDS list("borg", "cyborg", "robot", "unit", "model", "default", "standard", "engineering", "engineer", "medical", "medic", "miner", "mining", "service", "security", "janitor", "clown", "peacekeeper", "syndicate", "saboteur", "cargo", "science", "research", "ai", "shell")
/// A name ending in this many digits in a row is a serial number, not a name.
#define AI_API_CYBORG_NAME_SERIAL_DIGITS 2

// How the AI's cyborg state block labels who plays each cyborg.
#define AI_API_CYBORG_LABEL_CLAUDE "claude"
#define AI_API_CYBORG_LABEL_HUMAN "human"
/// Added to a cyborg's line in the AI's state when it is not linked to this AI or its laws are no longer synced.
#define AI_API_CYBORG_UNLINKED_MARK "unlinked: may not follow you"
/// Header of the AI's cyborg state block. Human cyborgs get Binary messages only.
#define AI_API_CYBORG_STATE_HEADER "Your cyborgs (claude ones can rename on your order; the job, rename, reflex and direct-order tools do not work on human ones, use Binary):"
