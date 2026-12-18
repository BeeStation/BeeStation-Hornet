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
/// Most tiles the door-ignoring search visits when it explains why no route exists.
#define AI_API_BORG_DIAGNOSE_MAX_NODES 6000
/// Most area names listed by the route tool.
#define AI_API_BORG_ROUTE_MAX_AREAS 12
/// Most doors listed by the route tool.
#define AI_API_BORG_ROUTE_MAX_DOORS 8
/// A move may take this many times the time its straight line would, before it gives up.
#define AI_API_BORG_MOVE_TIME_SLACK 4
