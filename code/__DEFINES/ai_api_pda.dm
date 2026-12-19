// PDA messages for the AI and the Claude cyborgs: sending through the game's messenger app, and receiving as events.

/// Event kind of a PDA message the silicon received.
#define AI_API_EVENT_PDA "pda"

/// Longest PDA message the pda_send tool sends.
#define AI_API_PDA_MAX_LENGTH 300
/// Most names an error lists when it shows who can be reached.
#define AI_API_PDA_LIST_MAX_NAMES 25
/// The least time between two messages of one messenger. The game's own messenger refuses a second one sooner.
#define AI_API_PDA_MIN_GAP (1 SECONDS)

/// Marks a PDA message that went to everyone at once.
#define AI_API_PDA_EVERYONE_ATTRIBUTE " everyone=\"true\""
/// Marks a PDA message that a machine sent, not a person.
#define AI_API_PDA_AUTOMATED_ATTRIBUTE " automated=\"true\""

/// The activity log place of a sent PDA message. %s is the recipient.
#define AI_API_PDA_LOG_PLACE "pda to %s"

/// Why a silicon that cannot act cannot send.
#define AI_API_PDA_INCAPACITATED_TEXT "You are incapacitated (unpowered, stunned or shut down) and cannot use your messenger. Wait until you recover."
/// Why a silicon without the messenger app cannot send.
#define AI_API_PDA_NO_MESSENGER_TEXT "You have no messenger app, so you can neither send nor receive PDA messages."
/// Why a silicon whose messenger is switched off cannot send.
#define AI_API_PDA_SENDING_OFF_TEXT "Your messenger has sending and receiving turned off, so you cannot send. It has to be switched on in the messenger app."
/// Why a message that went nowhere may have failed.
#define AI_API_PDA_NOT_SENT_TEXT "Not sent: the messaging server did not answer (no working message server, or the network is down), a signal jammer blocks you, or the text was refused."
/// Why a second message so soon is refused.
#define AI_API_PDA_TOO_SOON_TEXT "Not sent: your messenger sent another message less than a second ago. Send this one in your next step."
