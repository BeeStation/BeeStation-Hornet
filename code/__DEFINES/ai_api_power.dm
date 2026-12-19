// Limits and wording of the read-only power tools (code/modules/ai_api/silicon/power/).

/// How many tiles the cable and power machine scans look by default.
#define AI_API_POWER_DEFAULT_RANGE 7
/// The furthest the scans look, as far as search_view.
#define AI_API_POWER_MAX_RANGE AI_API_AWARE_SEARCH_MAX_RANGE
/// The most cable pieces cable_scan lists one by one.
#define AI_API_POWER_MAX_CABLE_LINES 40
/// The most loose cable ends cable_scan describes.
#define AI_API_POWER_MAX_LOOSE_ENDS 12
/// The most power nets cable_scan describes.
#define AI_API_POWER_MAX_NETS 8
/// The most distinct machine names listed for one net.
#define AI_API_POWER_MAX_MACHINE_NAMES 8
/// The most APCs named in one net report.
#define AI_API_POWER_MAX_APC_NAMES 8
/// The most nets power_trace reports for one cable tile.
#define AI_API_POWER_MAX_TRACED_NETS 3
/// The longest machine name put in a result.
#define AI_API_POWER_MAX_NAME_LENGTH 60
/// A net with at least this many APCs counts as part of the station grid even without an SMES or an engine.
#define AI_API_POWER_GRID_MIN_APCS 4
/// The character code just before "A", so that net number 1 becomes the letter A.
#define AI_API_POWER_LETTER_OFFSET 64
/// How many nets get a letter. Later nets are numbered.
#define AI_API_POWER_LETTER_COUNT 26
/// The percentage scale of charge and lit panel figures.
#define AI_API_POWER_PERCENT 100

/// The word for a target that is the cable on the viewer's own tile.
#define AI_API_POWER_DIRECTION_HERE "here"
/// What a machine or cable that is on no net is called in a listing.
#define AI_API_POWER_NO_NET "no net"

// Low station power watch (code/modules/ai_api/silicon/power/ai_api_power_watch.dm).

/// SMES charge, as a percent of the station's total SMES capacity, below which the AI is told power is low.
#define AI_API_POWER_LOW_PERCENT 25
/// How often the SMES are read.
#define AI_API_POWER_WATCH_INTERVAL (30 SECONDS)
/// Least time between two low power events.
#define AI_API_POWER_LOW_REPEAT (6 MINUTES)
