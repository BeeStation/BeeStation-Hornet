// Defines for the watch tool: "wake me when X happens", for the AI and its cyborgs.

/// Kind of the event a fired watch queues.
#define AI_API_EVENT_WATCH "watch"

/// Most watches one brain may have at a time.
#define AI_API_WATCH_MAX 10
/// Minutes a watch lasts when the model gives no length.
#define AI_API_WATCH_DEFAULT_MINUTES 10
/// Longest watch the model may ask for, in minutes.
#define AI_API_WATCH_MAX_MINUTES 30
/// Time between two passes of the shared watch timer.
#define AI_API_WATCH_TICK (1 SECONDS)
/// Passes between two checks of a watch that reads air, power or health, so it costs a fraction of a person watch.
#define AI_API_WATCH_SLOW_TICKS 10
/// Shortest time between two events of the same repeating watch.
#define AI_API_WATCH_REPEAT_COOLDOWN (10 SECONDS)

/// Longest target text the tool accepts, in characters.
#define AI_API_WATCH_MAX_TARGET_LENGTH 80
/// Longest name an event repeats, in characters.
#define AI_API_WATCH_MAX_NAME_LENGTH 40
/// Most areas that share a name which one watch listens to.
#define AI_API_WATCH_MAX_AREAS 20
/// Most names an error lists.
#define AI_API_WATCH_MAX_LISTED 5

/// Health percentage that person_health uses when the model gives none.
#define AI_API_WATCH_DEFAULT_HEALTH 50
/// Pressure in kPa that area_air uses when the model gives none.
#define AI_API_WATCH_DEFAULT_PRESSURE 80
/// Gas share in percent that area_air uses when the model gives a gas but no threshold.
#define AI_API_WATCH_DEFAULT_GAS_PERCENT 5
/// Largest threshold the tool accepts: pressure in kPa is the widest of the units.
#define AI_API_WATCH_MAX_THRESHOLD 5000

/// Gases area_air may watch, by the id the game uses.
#define AI_API_WATCH_GASES list(GAS_PLASMA, GAS_O2, GAS_CO2, GAS_N2, GAS_N2O, GAS_TRITIUM, GAS_WATER_VAPOR, GAS_BZ)
/// The actions of the watch tool.
#define AI_API_WATCH_ACTIONS list("start", "list", "cancel")
/// Largest watch id the tool accepts when cancelling.
#define AI_API_WATCH_MAX_ID 100000

/// Most keywords or phrases one words watch may hold.
#define AI_API_WATCH_MAX_PHRASES 5
/// Longest piece of a heard line a words event repeats, in characters.
#define AI_API_WATCH_MAX_HEARD_LENGTH 120
/// Most people one item_carried or crew event names.
#define AI_API_WATCH_MAX_REPORTED 3
/// Health percentage that borg_damaged uses when the model gives none.
#define AI_API_WATCH_DEFAULT_BORG_HEALTH 50
/// Integrity percentage that supermatter_threshold uses when the model gives none.
#define AI_API_WATCH_DEFAULT_INTEGRITY 80
/// What supermatter_threshold may read.
#define AI_API_WATCH_SM_METRICS list("integrity", "temperature", "power")
/// Passes of the shared timer between checks of a watch that reads a device or a list of people.
#define AI_API_WATCH_QUICK_TICKS 4
/// Passes between two checks of a watch that waits for a reading to cross a limit, so it fires within about a second of crossing.
#define AI_API_WATCH_THRESHOLD_TICKS 1
/// Passes between two checks of a watch that follows one person.
#define AI_API_WATCH_PERSON_TICKS 2
/// Lowest health percentage person_health may be set to (a person can sit far below crit).
#define AI_API_WATCH_MIN_HEALTH_THRESHOLD -100

/// Shortest watch the model may ask for with expires, in seconds.
#define AI_API_WATCH_MIN_SECONDS 10
/// Longest watch the model may ask for with expires, in seconds.
#define AI_API_WATCH_MAX_SECONDS (AI_API_WATCH_MAX_MINUTES * 60)
/// Longest note the model may attach to a watch, in characters.
#define AI_API_WATCH_MAX_NOTE_LENGTH 80
/// Longest word or phrase a words watch accepts, in characters.
#define AI_API_WATCH_MAX_WORD_LENGTH 40
/// Shortest time between two events of one words watch.
#define AI_API_WATCH_WORDS_COOLDOWN (5 SECONDS)
/// Old kind names the tool still accepts, and the kind each now is.
#define AI_API_WATCH_KIND_ALIASES list("person_area" = "enter", "person_lost" = "leave_view", "person_seen" = "leave_view", "radio_phrase" = "words")
