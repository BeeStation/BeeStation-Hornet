// Defines of the air_alarm tool (code/modules/ai_api/silicon/air_alarm).

/// Most ui_act calls one air_alarm call may make.
#define AI_API_AIR_ALARM_MAX_ACTS 60
/// Most device lines one air_alarm result lists.
#define AI_API_AIR_ALARM_MAX_LINES 30
/// Most handles the devices argument takes.
#define AI_API_AIR_ALARM_MAX_DEVICES 60
/// Most gas ids one gas list takes.
#define AI_API_AIR_ALARM_MAX_GASES 40
/// Longest gas id or mode name accepted.
#define AI_API_AIR_ALARM_MAX_WORD 40
/// The words of the vents' checks argument and the bits they stand for.
#define AI_API_AIR_ALARM_CHECKS list("none" = NONE, "external" = ATMOS_EXTERNAL_BOUND, "internal" = ATMOS_INTERNAL_BOUND, "both" = ATMOS_BOUND_MAX)
/// The words of the vents' direction argument and the pump directions they stand for.
#define AI_API_AIR_ALARM_DIRECTIONS list("release" = ATMOS_DIRECTION_RELEASING, "siphon" = ATMOS_DIRECTION_SIPHONING)
/// The words of the scrubbers' mode argument and the directions they stand for.
#define AI_API_AIR_ALARM_SCRUB_MODES list("scrubbing" = ATMOS_DIRECTION_SCRUBBING, "siphon" = ATMOS_DIRECTION_SIPHONING)
/// Gas ids listed in full when a scrubber filters few or many gases; beyond this a count is given.
#define AI_API_AIR_ALARM_MAX_LISTED_GASES 8
