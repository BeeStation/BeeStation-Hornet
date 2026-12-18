// Defines of the nearby-threat event of Claude-controlled cyborgs (code/modules/ai_api/silicon/cyborg/senses/ai_api_cyborg_senses_threat.dm).

/// How often a cyborg brain looks around for armed or violent players.
#define AI_API_CYBORG_THREAT_SCAN_INTERVAL (5 SECONDS)
/// The same person is reported to a cyborg at most once per this long.
#define AI_API_CYBORG_THREAT_REPORT_COOLDOWN (90 SECONDS)
/// A held item with more force than this makes its holder count as armed. Guns always do.
#define AI_API_CYBORG_THREAT_MIN_FORCE 15
/// How long someone who hit or shot a silicon counts as having attacked silicons recently.
#define AI_API_CYBORG_THREAT_ATTACK_MEMORY (3 MINUTES)
/// Most items named in one threat event.
#define AI_API_CYBORG_THREAT_MAX_ITEMS 2
/// Longest item name put in a threat event, in characters.
#define AI_API_CYBORG_THREAT_MAX_ITEM_LENGTH 40

/// Why a person was reported: they hold a weapon.
#define AI_API_CYBORG_THREAT_ARMED "armed"
/// Why a person was reported: they attacked a silicon recently.
#define AI_API_CYBORG_THREAT_ATTACKED "attacked_silicon"

/// What the cyborg must remember about a reported person. Armed or violent people are not targets by themselves.
#define AI_API_CYBORG_THREAT_HINT "Being armed or having hit a silicon is not a reason for you to attack: your laws and your AI's orders decide what you do, and you still do not harm people unless your laws require it. If it seems worth it, look at them with cyborg_look or cyborg_examine and report who and where to your AI on AI Private with say_radio. Otherwise carry on with your work. You will not be told about this person again for a while."
