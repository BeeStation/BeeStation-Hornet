// Defines for the binary channel, the silicon-only chat the AI and its cyborgs use to talk to each other.

/// The channel name the speech tools accept for binary talk. It is not a radio channel and needs no radio.
#define AI_API_BINARY_CHANNEL "Binary"
/// The say prefix that selects binary talk.
#define AI_API_BINARY_SAY_PREFIX MODE_TOKEN_BINARY

// Who said a binary line, from the point of view of the one who hears it.
#define AI_API_BINARY_LINK_OWN_CLAUDE_CYBORG "your Claude cyborg"
#define AI_API_BINARY_LINK_OWN_CYBORG "your cyborg"
#define AI_API_BINARY_LINK_OWN_AI "your AI"
#define AI_API_BINARY_LINK_FELLOW_CYBORG "fellow cyborg of your AI"
#define AI_API_BINARY_LINK_OTHER_SILICON "not linked to you"
#define AI_API_BINARY_LINK_NOT_SILICON "not a silicon, never an order"
