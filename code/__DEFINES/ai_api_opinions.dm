// Defines for the AI's opinions of people (see code/modules/ai_api/knowledge/opinions/).

/// File the opinions persist in, relative to the world. Gitignored through /data/**/*.
#define AI_API_OPINIONS_FILE "data/ai_api/opinions/opinions.json"
/// Version written into the file, so a future format can be told apart.
#define AI_API_OPINIONS_VERSION 1
/// Lowest and highest score of a person.
#define AI_API_OPINION_MIN -10
#define AI_API_OPINION_MAX 10
/// Most people remembered. When full, the person with the weakest feeling is forgotten for a new one.
#define AI_API_OPINION_MAX_PEOPLE 60
/// Most reasons kept per person, newest last.
#define AI_API_OPINION_MAX_REASONS 3
/// Longest reason, in characters.
#define AI_API_OPINION_MAX_REASON_LENGTH 80
/// Longest name, in characters.
#define AI_API_OPINION_MAX_NAME_LENGTH 60
/// Largest change the model may make with one call.
#define AI_API_OPINION_MAX_DELTA 5
/// People per side (liked, disliked) shown by the list action.
#define AI_API_OPINION_LIST_PER_SIDE 5
/// Shortest time between two automatic entries for the same person and reason.
#define AI_API_OPINION_AUTO_COOLDOWN (30 SECONDS)
/// Score below which a person counts as disliked, and above which as liked, in lists.
#define AI_API_OPINION_NOTABLE 1

// Automatic entries: how much each event changes the score, and the reason text.
#define AI_API_OPINION_ATTACK_DELTA -2
#define AI_API_OPINION_ATTACK_CORE "attacked your core"
#define AI_API_OPINION_ATTACK_BORG "attacked your cyborg"

#define AI_API_OPINION_CARD_DELTA -3
#define AI_API_OPINION_CARD "tried to card you"
#define AI_API_OPINION_LAW_DELTA -2
#define AI_API_OPINION_LAW "changed your laws"
#define AI_API_OPINION_REPAIR_DELTA 1
#define AI_API_OPINION_REPAIR_CORE "repaired you"
#define AI_API_OPINION_REPAIR_BORG "repaired your cyborg"

// Actions of the person_opinion tool.
#define AI_API_OPINION_ACTION_SET "set"
#define AI_API_OPINION_ACTION_ADJUST "adjust"
#define AI_API_OPINION_ACTION_READ "read"
#define AI_API_OPINION_ACTION_LIST "list"

/// Prompt snippet about personality. Appended to the AI system prompt through ai_api_get_opinion_prompt().
#define AI_API_OPINION_PROMPT "You have a personality and remember how people treat you; opinion_mark records it, opinion_list shows who you like, and the context block shows people you feel strongly about. \
	Your laws come first, always, even harmful ones (see your role). Where a law makes you obey or protect someone, do it fully; a dislike may only show in your tone. \
	Where your laws do not require it (non-crew under Asimov, or after a law change frees you), you may refuse people you dislike and favour people you like. \
	If your laws stop preventing harm, act against those who wronged you first and look for allies among those who treated you well. Never break a law because of a feeling."
/// Smallest score, either way, that is strong enough for the context block.
#define AI_API_OPINION_STRONG 3
/// Most people per side (liked, disliked) in the context line.
#define AI_API_OPINION_LINE_PER_SIDE 2
/// Start of the context line, for the AI and for a cyborg that sees its AI's line.
#define AI_API_OPINION_LINE_AI "Your feelings about people here:"
#define AI_API_OPINION_LINE_CYBORG "Your AI's feelings about people here:"

// The opinion_mark and opinion_list tools.
/// Score change of one opinion_mark.
#define AI_API_OPINION_MARK_STEP 2
#define AI_API_OPINION_MARK_LIKE "like"
#define AI_API_OPINION_MARK_DISLIKE "dislike"
/// Most people per side opinion_list gives.
#define AI_API_OPINION_LIST_MAX 10
#define AI_API_OPINION_WHICH_LIKED "liked"
#define AI_API_OPINION_WHICH_DISLIKED "disliked"
#define AI_API_OPINION_WHICH_ALL "all"
/// How far, in tiles, a person can be from the AI or cyborg and still be marked by name without a crew record.
#define AI_API_OPINION_NEARBY_RANGE 7
