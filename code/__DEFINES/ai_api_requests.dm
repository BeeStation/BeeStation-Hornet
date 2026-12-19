// Requests: lines from people that ask a silicon for something, or call for help. Found in code, so they cost no tokens.

/// Marks a heard line as work for the silicon. Same place as mentions_you.
#define AI_API_REQUEST_ATTRIBUTE " request=\"true\""

/// Whole-word phrases (lowercase, punctuation removed) of a general call for help.
#define AI_API_REQUEST_HELP_PHRASES list("help", "medic", "medbay", "doctor", "someone fix", "somebody fix", "someone repair", "somebody repair", "fix this", "i m hurt", "im hurt", "i am hurt", "hurt", "injured", "bleeding", "dying", "breach", "breached", "fire", "open the door", "open door", "let me out", "i m stuck", "im stuck", "i m trapped", "no power", "power out", "depressurized")
/// Words in a call for help that mean someone is hurt, so a Medical cyborg fits.
#define AI_API_REQUEST_MEDICAL_WORDS list("medic", "medbay", "doctor", "hurt", "injured", "bleeding", "dying", "dead", "crit", "critical", "wounded", "heal", "burned", "poisoned", "unconscious")
/// Words in a call for help about the station itself, so an Engineering cyborg fits.
#define AI_API_REQUEST_ENGINEERING_WORDS list("breach", "breached", "hull", "fire", "burning", "power", "depressurized", "vacuum", "atmos", "engineering", "engineer", "supermatter", "delam", "flooding")
/// Words that name the AI as the one asked.
#define AI_API_REQUEST_AI_ROLE_WORDS list("ai", "silicon", "silicons")
/// Words that name a cyborg as the one asked.
#define AI_API_REQUEST_CYBORG_ROLE_WORDS list("borg", "borgs", "cyborg", "cyborgs", "robot", "robots", "silicon", "silicons")

/// The same speaker raises one request need at most this often.
#define AI_API_REQUEST_DEDUPE_TIME (60 SECONDS)
/// How long a request need stays on the board.
#define AI_API_REQUEST_LIFETIME (5 MINUTES)
/// How long a request that names a cyborg is shown to that cyborg only.
#define AI_API_REQUEST_PREFERENCE_TIME (60 SECONDS)
/// Longest part of the speaker's words kept in a need.
#define AI_API_REQUEST_MAX_QUOTE 60
/// Longest speaker name kept in a need.
#define AI_API_REQUEST_MAX_NAME 30
/// Summary text for a request whose speaker the silicon cannot place.
#define AI_API_REQUEST_LOCATION_UNKNOWN " (location unknown: ask)"
/// A person above this percent of health counts as treated.
#define AI_API_REQUEST_HEALTHY_PERCENT 50
/// Seconds between the game's checks of a claimed request.
#define AI_API_REQUEST_CHECK_SECONDS 30
/// Seconds between pings of a claimed request that has no game check.
#define AI_API_REQUEST_PING_SECONDS 120

// What the game can check about a claimed request.
#define AI_API_REQUEST_CHECK_NONE "none"
/// Done when the person is in a sleeper or above AI_API_REQUEST_HEALTHY_PERCENT health.
#define AI_API_REQUEST_CHECK_PERSON "person"
/// Done when the area is powered.
#define AI_API_REQUEST_CHECK_POWER "power"
