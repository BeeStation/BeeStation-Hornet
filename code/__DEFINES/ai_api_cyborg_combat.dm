// Defines of the cyborg combat tools: firing spots, choke points and building (silicon/cyborg/combat)

// Search limits
/// Most spots a search tool lists.
#define AI_API_BORG_COMBAT_MAX_RESULTS 5
/// How far around the cyborg firing spots are looked for, in tiles.
#define AI_API_BORG_COMBAT_SPOT_RADIUS 7
/// Farthest a firing spot may be from its target, in tiles.
#define AI_API_BORG_COMBAT_MAX_FIRE_RANGE 9
/// Nearest a firing spot may be to its target, in tiles.
#define AI_API_BORG_COMBAT_MIN_FIRE_RANGE 2
/// Most firing spots with a clear line that are checked for the target's walking route.
#define AI_API_BORG_COMBAT_MAX_CANDIDATES 30
/// Longest walk of the target that is searched for, in steps.
#define AI_API_BORG_COMBAT_WALK_DEPTH 14
/// Most tiles one walking search visits.
#define AI_API_BORG_COMBAT_WALK_NODES 300
/// Most spots checked for a path from the cyborg.
#define AI_API_BORG_COMBAT_PATH_CHECKS 10
/// Longest path from the cyborg to a spot, in steps.
#define AI_API_BORG_COMBAT_PATH_LENGTH 40
/// How far around the cyborg choke points are looked for, in tiles.
#define AI_API_BORG_CHOKE_RADIUS 10

// Laser line results
#define AI_API_FIRE_LINE_CLEAR 0
#define AI_API_FIRE_LINE_GLASS 1
#define AI_API_FIRE_LINE_BLOCKED 2
/// What a laser passes through: tables, glass and grilles.
#define AI_API_BORG_LASER_PASS_FLAGS (PASSTABLE | PASSTRANSPARENT | PASSGRILLE)

// Building
/// Most tiles one build call takes.
#define AI_API_BORG_BUILD_MAX_TILES 6
/// Farthest a tile to build on may be from the cyborg, in tiles.
#define AI_API_BORG_BUILD_MAX_DISTANCE 25
/// Longest text of the tiles argument.
#define AI_API_BORG_BUILD_MAX_TILES_TEXT 120
/// A walk to a build site gives up after this long.
#define AI_API_BORG_BUILD_WALK_TIMEOUT (20 SECONDS)
/// A whole build job gives up after this long.
#define AI_API_BORG_BUILD_JOB_TIMEOUT (5 MINUTES)
/// How often a job looks at the walk and the build, in deciseconds.
#define AI_API_BORG_BUILD_POLL_TIME 5
/// Steps the cyborg takes by itself to a tile this close, before it asks the walk behaviour.
#define AI_API_BORG_BUILD_NEAR_STEPS 6
/// Iron sheets the plating of a wall costs on top of its girder.
#define AI_API_BORG_BUILD_WALL_PLATING_SHEETS 2
/// The build argument that cancels a running job.
#define AI_API_BORG_BUILD_STOP "stop"

// Keeping a person down
/// How often the keep-down job looks at its target, in deciseconds.
#define AI_API_BORG_KEEPDOWN_TICK 5
/// The job gives up after this long.
#define AI_API_BORG_KEEPDOWN_TIMEOUT (2 MINUTES)
/// The target is stunned again when less than this is left of its stun, sleep or knockdown.
#define AI_API_BORG_KEEPDOWN_MARGIN (3 SECONDS)
/// Fewest time between two applications of a stun or injection.
#define AI_API_BORG_KEEPDOWN_MIN_INTERVAL (1.5 SECONDS)
/// A target in stamina crit is hit again this often, as its remaining time is not known.
#define AI_API_BORG_KEEPDOWN_STAMCRIT_INTERVAL (6 SECONDS)
/// Most units of one sedative a target may hold before the borg stops injecting more.
#define AI_API_BORG_KEEPDOWN_SEDATIVE_MAX 15
/// The cell charge percentage under which the job ends, so the cyborg is not left dead.
#define AI_API_BORG_KEEPDOWN_MIN_CHARGE 8
/// Failed applications in a row before the job gives up.
#define AI_API_BORG_KEEPDOWN_MAX_FAILURES 3
/// A target this far away, with no drag running, is lost.
#define AI_API_BORG_KEEPDOWN_LOST_RANGE 10
/// Within this distance the cyborg steps up to the target by itself; farther it follows.
#define AI_API_BORG_KEEPDOWN_NEAR 3
/// How the target is kept down.
#define AI_API_BORG_KEEPDOWN_AUTO "auto"
#define AI_API_BORG_KEEPDOWN_STUN "stun"
#define AI_API_BORG_KEEPDOWN_SEDATE "sedate"
/// The reagents that put someone to sleep through a hypospray.
#define AI_API_BORG_SEDATIVES list(/datum/reagent/medicine/morphine, /datum/reagent/toxin/chloralhydrate, /datum/reagent/toxin/sodium_thiopental)
