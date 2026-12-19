// Defines of the malfunctioning AI tools of the AI API (code/modules/ai_api/silicon/malf).

/// malf_shunt action: list the APCs the AI has hacked.
#define AI_API_MALF_SHUNT_LIST "list"
/// malf_shunt action: move into a hacked APC.
#define AI_API_MALF_SHUNT_ENTER "enter"
/// malf_shunt action: move back to the main core.
#define AI_API_MALF_SHUNT_RETURN "return"
/// Every action of malf_shunt.
#define AI_API_MALF_SHUNT_ACTIONS list(AI_API_MALF_SHUNT_LIST, AI_API_MALF_SHUNT_ENTER, AI_API_MALF_SHUNT_RETURN)
/// Most hacked APCs one malf_shunt list shows.
#define AI_API_MALF_MAX_LISTED_APCS 30
/// At or below this core health percent a damage event tells a malf AI that it can shunt.
#define AI_API_MALF_CORE_LOW_PERCENT 60
/// Said to a shunted malf AI that uses any malf tool except malf_shunt.
#define AI_API_MALF_SHUNTED_ERROR "You are shunted into an APC, so your modules are in the main core. Use malf_shunt with action return first."
/// Directions Rolling Servos can roll in, by the word the model gives as target.
#define AI_API_MALF_ROLL_DIRECTIONS list("north" = NORTH, "south" = SOUTH, "east" = EAST, "west" = WEST)
/// The skill whose text a malf AI gets inline in its first malf event.
#define AI_API_MALF_INTRO_SKILL "malfunction"
/// The skill whose text a malf AI gets inline in its first core damage event.
#define AI_API_MALF_DEFENSE_SKILL "malf_self_defense"
