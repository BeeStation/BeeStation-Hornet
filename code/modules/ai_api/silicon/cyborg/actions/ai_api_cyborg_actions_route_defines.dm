// Staged moves and route planning of the cyborg (silicon/cyborg/actions)

/// The hop target of a staged move: an open tile partway to the real destination.
#define BB_API_BORG_MOVE_HOP "ai_api_borg_move_hop"

/// Destinations further than this, in tiles, are walked in hops of about this length, each pathed separately.
#define AI_API_BORG_HOP_DISTANCE 50
/// How far around the ideal hop point an open tile is looked for, in tiles.
#define AI_API_BORG_HOP_SEARCH_RADIUS 8
/// How many times the hop length may be halved when no open tile is found near the ideal point.
#define AI_API_BORG_HOP_SHRINK_STEPS 3
/// Hops that may fail before the whole move gives up.
#define AI_API_BORG_MAX_HOP_FAILURES 4
/// Longest path the route tool plans, in steps.
#define AI_API_BORG_ROUTE_PATH_LENGTH 250
/// Most tiles a route search visits before it gives up.
#define AI_API_BORG_PLAN_MAX_NODES 20000
/// Most area names listed by the route tool.
#define AI_API_BORG_ROUTE_MAX_AREAS 12
/// Most doors listed by the route tool.
#define AI_API_BORG_ROUTE_MAX_DOORS 8
/// A move may take this many times the time its straight line would, before it gives up.
#define AI_API_BORG_MOVE_TIME_SLACK 4

// Route planning flags: what the route search may walk through
/// Doors a cyborg has to be helped through: closed firelocks, bolted airlocks.
#define AI_API_BORG_ROUTE_ASSISTED_DOORS (1<<0)
/// Every door, even those that cannot be passed. Used to find out which doors block.
#define AI_API_BORG_ROUTE_ALL_DOORS (1<<1)
/// Tiles that are on fire, open space or otherwise unsafe. Used to find out whether a hazard blocks.
#define AI_API_BORG_ROUTE_HAZARDS (1<<2)

/// Times the move tries to open the same door before it gives up (a bolted airlock needs two: unbolt, then open).
#define AI_API_BORG_MAX_DOOR_ATTEMPTS 5

// Coordinates and areas
/// Longest text that is tried as coordinates.
#define AI_API_BORG_MAX_COORD_TEXT 24
/// How far from a requested coordinate an open tile is looked for when the exact tile is not walkable, in tiles.
#define AI_API_BORG_COORD_SEARCH_RANGE 2
/// Closest areas named in a "no such area" error.
#define AI_API_BORG_MAX_SUGGESTED_AREAS 6
/// Areas shown on one page of cyborg_list_areas.
#define AI_API_BORG_AREA_PAGE_SIZE 15
/// Shortest word of a query that is matched against the words of area names.
#define AI_API_BORG_MIN_WORD_LENGTH 3
/// Area match quality, best first.
#define AI_API_BORG_AREA_MATCH_EXACT 1
#define AI_API_BORG_AREA_MATCH_PREFIX 2
#define AI_API_BORG_AREA_MATCH_SUBSTRING 3
#define AI_API_BORG_AREA_MATCH_WORDS 4
