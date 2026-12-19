// Defines of the cyborg wire hacking tool (code/modules/ai_api/silicon/cyborg/wires)

// The actions of cyborg_wires
#define AI_API_WIRES_ACTION_PANEL_OPEN "panel_open"
#define AI_API_WIRES_ACTION_PANEL_CLOSE "panel_close"
#define AI_API_WIRES_ACTION_LIST "list"
#define AI_API_WIRES_ACTION_PULSE "pulse"
#define AI_API_WIRES_ACTION_CUT "cut"
#define AI_API_WIRES_ACTION_MEND "mend"
/// Every action of cyborg_wires, in the order the schema shows them.
#define AI_API_WIRES_ACTIONS list(AI_API_WIRES_ACTION_PANEL_OPEN, AI_API_WIRES_ACTION_PANEL_CLOSE, AI_API_WIRES_ACTION_LIST, AI_API_WIRES_ACTION_PULSE, AI_API_WIRES_ACTION_CUT, AI_API_WIRES_ACTION_MEND)

/// Longest wire colour name accepted.
#define AI_API_WIRES_MAX_COLOR_LENGTH 20
/// Most wires printed by the list action. Airlocks have at most 16.
#define AI_API_WIRES_MAX_LISTED 24
/// Most status lines printed in a result.
#define AI_API_WIRES_MAX_STATUS_LINES 10

/// The tgui interface name of a wire panel, as the game opens it for a player.
#define AI_API_WIRES_INTERFACE "Wires"
/// The ui_act actions of the wire panel.
#define AI_API_WIRES_UI_CUT "cut"
#define AI_API_WIRES_UI_PULSE "pulse"

/// The usage line every error of cyborg_wires ends with.
#define AI_API_WIRES_USAGE "Usage: cyborg_wires target=<machine name or \"x,y\"> action=<panel_open|panel_close|list|pulse|cut|mend> wire=<colour, only for pulse, cut and mend>. Typical order: stand next to the machine, panel_open, list, then pulse, cut or mend a colour, then panel_close."
