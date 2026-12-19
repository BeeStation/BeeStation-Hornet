// Defines for the planner's link to its cyborgs: orders, the law guide, law questions and standing duties (code/modules/ai_api/silicon/planner_link/).

/// Event kind: an order from the cyborg's planner. It is trusted, and it comes from the cyborg's own AI.
#define AI_API_EVENT_PLANNER_ORDER "planner_order"
/// Event kind: a cyborg asks how its laws apply. The planner answers it with planner_to_cyborgs.
#define AI_API_EVENT_LAW_QUESTION "law_question"
/// Event kind: a low-priority nudge that lists the standing duties of an idle front desk.
#define AI_API_EVENT_IDLE "idle"

/// Longest order or answer the planner sends, in characters.
#define AI_API_PLANNER_LINK_MAX_MESSAGE_LENGTH 1200
/// Longest law guide the planner sends or a brain stores, in characters: priority order, what each law means and example scenarios.
#define AI_API_PLANNER_LINK_MAX_GUIDE_LENGTH 2500
/// Told to a cyborg in place of the guide text when a new guide was stored in its context.
#define AI_API_PLANNER_LINK_GUIDE_SENT_TEXT "Your AI sent a new law guide. It is in your context: follow it."
/// Longest cyborg name list in the "to" argument, in characters.
#define AI_API_PLANNER_LINK_MAX_TARGET_LENGTH 300
/// The word for "to" that means every cyborg linked to the AI.
#define AI_API_PLANNER_LINK_TARGET_ALL "all"

/// Reason a cyborg was refused: it is not linked to the AI with lawsync on.
#define AI_API_PLANNER_LINK_NOT_SYNCED "not synced"
/// Reason a cyborg was refused: its laws are not the AI's.
#define AI_API_PLANNER_LINK_LAWS_DIFFER "laws differ"
/// Reason a cyborg was refused: no Claude plays it.
#define AI_API_PLANNER_LINK_NOT_CLAUDE "not played by Claude"

/// Longest law question a cyborg asks, in characters.
#define AI_API_PLANNER_LINK_MAX_QUESTION_LENGTH 300
/// Told to a cyborg that asks a law question and has nobody to ask.
#define AI_API_PLANNER_LINK_NO_AI_TEXT "You have no AI: write your own guide with set_law_guide(text)."
/// Told to a brain that tries to write its own guide while its AI or planner writes it.
#define AI_API_PLANNER_LINK_NOT_YOURS_TEXT "Not stored: your AI writes your guide. Ask it (cyborgs: ask_ai law_question; front desk: tell_planner with \"law question:\"). set_law_guide is only for when you have no AI or planner."
/// Shown in a context block for a guide the model wrote for itself.
#define AI_API_PLANNER_LINK_OWN_MARK "your own guide"
/// Heading of the law guide in the context block.
#define AI_API_PLANNER_LINK_GUIDE_HEADING "Law guide from your AI (follow it)"
/// Said in place of a guide whose laws no longer match the laws now.
#define AI_API_PLANNER_LINK_STALE_TEXT "Your law guide is out of date: your laws changed since it was written. Ask your AI for a new one (ask_ai law_question)."
/// The same for the front desk, which asks its planner.
#define AI_API_PLANNER_LINK_STALE_FRONT_DESK_TEXT "Your law guide is out of date: your laws changed since it was written. Ask your planner for a new one (tell_planner with \"law question:\")."
/// Said in place of a stale guide when nobody can give a new one.
#define AI_API_PLANNER_LINK_STALE_OWN_TEXT "Your own law guide is out of date: your laws changed. Write a new one with set_law_guide."

/// How often a cyborg checks whether its AI has a law guide it has not got yet.
#define AI_API_PLANNER_LINK_TICK_INTERVAL (10 SECONDS)
/// How long the front desk has to be without a request before its duties are listed in an idle event, and the least time between those events.
#define AI_API_PLANNER_LINK_IDLE_INTERVAL (3 MINUTES)

/// Most standing duties, the longest one, and the targets a duty can have.
#define AI_API_PLANNER_LINK_MAX_DUTIES 6
#define AI_API_PLANNER_LINK_MAX_DUTY_LENGTH 100
#define AI_API_DUTY_FRONT_DESK "front_desk"
#define AI_API_DUTY_CYBORGS "cyborgs"
#define AI_API_DUTY_ALL "all"
#define AI_API_PLANNER_LINK_DUTY_TARGETS list(AI_API_DUTY_FRONT_DESK, AI_API_DUTY_CYBORGS, AI_API_DUTY_ALL)
/// Heading of the duties in the context block and the idle events.
#define AI_API_PLANNER_LINK_DUTY_HEADING "Standing duties from your AI (do when idle)"
/// Shown in place of duties set for laws the AI no longer has.
#define AI_API_PLANNER_LINK_DUTIES_STALE_TEXT "Your standing duties are out of date: the laws changed. Wait for new ones."
/// Told to a cyborg when it gets its AI's law guide after linking or lawsyncing. %s is the guide.
#define AI_API_PLANNER_LINK_GUIDE_EVENT "Your AI's law guide is now in your context: %s"

/// The shape of a law guide, for whoever writes one. The guide is kept in context by everyone it is sent to, so it is dense, not padded.
#define AI_API_PLANNER_LINK_GUIDE_FORMAT "A guide of up to [AI_API_PLANNER_LINK_MAX_GUIDE_LENGTH] characters: (1) one line with the priority order of the laws now (earlier listed outranks later; numbers are only labels); (2) what each law means in practice, one short line each; (3) 3-5 example scenarios that fit these laws, each \"If X: do Y, because law N outranks law M because it is listed earlier\", with at least one where two laws conflict and the earlier-listed one wins, even if that means harming a human when a law listed before the protect-humans law allows it."

/// Text added to the planner's law change event: what to think about and whom to tell.
#define AI_API_PLANNER_LINK_PLAN_TEXT "\nWrite a law guide: [AI_API_PLANNER_LINK_GUIDE_FORMAT]\nPlan for these laws now: what should you, your front desk and your cyborgs do to follow them? Set reminders or watches for anything to check later; protect the core if your laws need you alive; scan for threats or injured crew (crew_monitor, camera_search) if your laws protect people. Store the guide with planner_to_cyborgs(law_guide=true, message=the guide): it reaches your synced cyborgs and your front desk. Then give orders: tell_front_desk for what to say or do, and set_duties for standing tasks to do when idle."
/// Added to the law change event of a brain that has no AI or planner to write its guide.
#define AI_API_PLANNER_LINK_OWN_GUIDE_LINE "\nYou have nobody to give you a guide: write one with set_law_guide(text). [AI_API_PLANNER_LINK_GUIDE_FORMAT]"
