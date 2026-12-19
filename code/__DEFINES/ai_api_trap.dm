// Defines for the set_trap tool: bait a person into a room, then bolt the doors and arm the turrets in game code.

/// Kind of the events a trap queues.
#define AI_API_EVENT_TRAP "trap"

/// Most traps one brain may have armed at a time.
#define AI_API_TRAP_MAX_ACTIVE 2
/// Shortest, default and longest time a trap stays armed, in seconds.
#define AI_API_TRAP_MIN_SECONDS 10
#define AI_API_TRAP_DEFAULT_SECONDS 300
#define AI_API_TRAP_MAX_SECONDS 1200
/// Most doors one trap bolts.
#define AI_API_TRAP_MAX_DOORS 12
/// Time between closing an open door and bolting it, so it is shut when the bolts drop.
#define AI_API_TRAP_BOLT_DELAY (2 SECONDS)
/// Longest target or area text the tool accepts, in characters.
#define AI_API_TRAP_MAX_QUERY_LENGTH 80
/// Longest name put in an event or a plan, in characters.
#define AI_API_TRAP_MAX_NAME_LENGTH 40

// What the turrets are set to when the trap springs.
#define AI_API_TRAP_MODE_STUN "stun"
#define AI_API_TRAP_MODE_LETHAL "lethal"

// What the trap does when someone else is in the room.
#define AI_API_TRAP_BYSTANDERS_ABORT "abort"
#define AI_API_TRAP_BYSTANDERS_IGNORE "ignore"

// Where a trap is in its life.
/// Listening for the target to walk in.
#define AI_API_TRAP_ARMED 1
/// The target is in, but someone else is too: listening for them to leave.
#define AI_API_TRAP_WAITING 2
/// Springing or sprung: it does not listen any more.
#define AI_API_TRAP_SPRUNG 3
