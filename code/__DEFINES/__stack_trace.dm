/// Per the DM reference, spawn(-1) will execute the spawned code immediately until a block is met.
#define MAKE_SPAWN_ACT_LIKE_WAITFOR -1

/// gives us the stack trace from CRASH() without ending the current proc.
#define stack_trace(msg) spawn(MAKE_SPAWN_ACT_LIKE_WAITFOR) { CRASH(msg); }
