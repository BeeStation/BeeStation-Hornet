// Defines for the AI's coordinate helpers and the cyborg route check.

/// Longest path, in steps, the route check searches for.
#define AI_API_COORD_PATH_LENGTH 150
/// Most tiles the route check's door-ignoring search visits before giving up.
#define AI_API_COORD_FLOOD_MAX_NODES 6000
/// Steps between two waypoints listed in a route.
#define AI_API_COORD_WAYPOINT_STEP 10
/// Most waypoints listed in a route, the destination included.
#define AI_API_COORD_MAX_WAYPOINTS 8
/// Most doors listed in a route check.
#define AI_API_COORD_MAX_DOORS 12
/// Longest destination or cyborg name accepted by the route check, in characters.
#define AI_API_COORD_MAX_QUERY_LENGTH 80
/// Furthest, in tiles, from a requested eye position that camera_goto looks for a tile the cameras cover.
#define AI_API_COORD_NEAREST_COVERED_RANGE 12
