// Defines for the cyborg kit tools: listing the module items and using them (cyborg_use_item, cyborg_rcd).

/// Longest name of a module item in the context line and the status text. A cut name is still a prefix, so it still selects the item.
#define AI_API_CYBORG_ITEM_NAME_LENGTH 32
/// Most module item entries named in the context line; the rest are counted.
#define AI_API_CYBORG_CONTEXT_MODULE_ITEMS_MAX 40

/// Longest name of what a storage apparatus holds, in the item line.
#define AI_API_CYBORG_HELD_NAME_LENGTH 24

// The actions of cyborg_rcd.
#define AI_API_RCD_ACTION_FLOOR "floor"
#define AI_API_RCD_ACTION_WALL "wall"
#define AI_API_RCD_ACTION_AIRLOCK "airlock"
#define AI_API_RCD_ACTION_DECONSTRUCT "deconstruct"
#define AI_API_RCD_ACTION_STATUS "status"
/// Every action cyborg_rcd accepts.
#define AI_API_RCD_ACTIONS list(AI_API_RCD_ACTION_FLOOR, AI_API_RCD_ACTION_WALL, AI_API_RCD_ACTION_AIRLOCK, AI_API_RCD_ACTION_DECONSTRUCT, AI_API_RCD_ACTION_STATUS)

// The actions of cyborg_rpd.
#define AI_API_RPD_ACTION_SET "set"
#define AI_API_RPD_ACTION_STATUS "status"
#define AI_API_RPD_ACTION_BUILD "build"
#define AI_API_RPD_ACTION_DESTROY "destroy"
#define AI_API_RPD_ACTION_WRENCH_MODE "wrench_mode"
/// Every action cyborg_rpd accepts.
#define AI_API_RPD_ACTIONS list(AI_API_RPD_ACTION_SET, AI_API_RPD_ACTION_STATUS, AI_API_RPD_ACTION_BUILD, AI_API_RPD_ACTION_DESTROY, AI_API_RPD_ACTION_WRENCH_MODE)

// The RPD's own values, which its file undefines after use: category numbers, and the bit of wrench mode in its mode flags.
/// Category of the RPD that lays atmospherics pipes and devices.
#define AI_API_RPD_CATEGORY_ATMOS 0
/// Category of the RPD that lays disposal pipes.
#define AI_API_RPD_CATEGORY_DISPOSAL 1
/// Category of the RPD that lays transit tubes.
#define AI_API_RPD_CATEGORY_TRANSIT 2
/// Category name to the RPD's category number.
#define AI_API_RPD_CATEGORIES list("atmos" = AI_API_RPD_CATEGORY_ATMOS, "disposal" = AI_API_RPD_CATEGORY_DISPOSAL, "transit" = AI_API_RPD_CATEGORY_TRANSIT)
/// The RPD mode flag that wrenches each piece down as it is built.
#define AI_API_RPD_WRENCH_MODE (1<<1)
/// The fewest and most piping layers an RPD has.
#define AI_API_RPD_MIN_LAYER 1
#define AI_API_RPD_MAX_LAYER 5
/// The layers that only some pieces can be built on.
#define AI_API_RPD_LIMITED_LAYERS list(AI_API_RPD_MIN_LAYER, AI_API_RPD_MAX_LAYER)
/// Most recipe names listed in an error.
#define AI_API_RPD_MAX_LISTED_RECIPES 40
