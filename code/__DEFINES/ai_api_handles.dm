// Handles: short ids like "#12" that the model uses to name a thing it found earlier.

/// What every handle starts with.
#define AI_API_HANDLE_PREFIX "#"
/// Most handles one brain keeps. The oldest are dropped first.
#define AI_API_HANDLE_MAX_STORED 400
/// Longest handle text accepted, "#" and digits.
#define AI_API_HANDLE_MAX_LENGTH 8
/// Most handles check_handles and the batch form of interface_set_power take in one call.
#define AI_API_HANDLE_MAX_BATCH 20
/// Longest line a batch reports for one handle.
#define AI_API_HANDLE_MAX_LINE_LENGTH 160
/// Room kept at the end of a cut tool result for the note that says where the full text is saved.
#define AI_API_RESULT_SPILL_NOTE_ROOM 300
