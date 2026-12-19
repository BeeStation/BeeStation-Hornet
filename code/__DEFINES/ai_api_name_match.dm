// Defines for how the AI API writes and matches the names of things, areas and machines.

/// Longest name ai_api_display_name() keeps.
#define AI_API_NAME_MAX_LENGTH 120
/// Length of the random id that ends the names of machines such as "Hydroponics firelock h4Pns" (the default of assign_random_name()).
#define AI_API_SHORT_ID_LENGTH 5
/// Tiles from a named area within which a crystal counts as near that area.
#define AI_API_NAME_AREA_CRYSTAL_RANGE 25
/// Shortest word of a query that is used to suggest area names sharing it.
#define AI_API_AWARE_MIN_SUGGEST_WORD 3
