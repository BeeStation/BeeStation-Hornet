// Defines for the AI's listening through intercoms and for the marker on speech that mentions it.

/// Most intercoms the AI may listen through at once. Every heard line costs tokens.
#define AI_API_SURVEILLANCE_MAX_TAPS 5
/// Shortest word of the AI's own name that counts as a mention. Shorter words match too much ordinary speech.
#define AI_API_SURVEILLANCE_MIN_NAME_WORD 4
/// The attribute added to a speech or radio tag when the speaker talked about the AI.
#define AI_API_MENTION_ATTRIBUTE " mentions_you=\"true\""
/// Whole words that mean a speaker may be talking about the AI. Matched ignoring case and punctuation.
#define AI_API_MENTION_KEYWORDS list("ai", "rogue", "malf", "malfunction", "malfunctioning", "card", "law", "laws", "upload", "core", "turret", "turrets", "silicon", "shutdown", "reset", "purge")

// Indexes of an entry of the AI's tapped intercoms.
#define AI_API_TAP_INTERCOM 1
#define AI_API_TAP_WAS_BROADCASTING 2
#define AI_API_TAP_WAS_LISTENING 3
#define AI_API_TAP_WAS_FREQUENCY 4
#define AI_API_TAP_STEALTH 5
