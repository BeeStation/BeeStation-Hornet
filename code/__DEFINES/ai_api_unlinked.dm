// Defines for the brains that plan for themselves (unlinked cyborgs) and for the chat the game repeats as events.

/// Chat lines that open a law change notice or a law dump. The brain is told of a law change by an event, so they only repeat it: the planner gets law_change, a linked cyborg its planner's order, an unlinked one its own law_change.
#define AI_API_FEEDBACK_LAW_HEADERS list("Your laws have been changed.", "Obey these laws:")

/// Tool result for set_duties on a cyborg that has an AI to set its duties.
#define AI_API_UNLINKED_DUTIES_LINKED_TEXT "Your AI sets your duties. Only a cyborg with no AI, or with lawsync off, sets its own: use ask_ai if you need other work."
/// Said after a cyborg stores duties for itself.
#define AI_API_UNLINKED_DUTIES_NOTE "They show in your context and in your idle events until you set new ones or your laws change."
/// Added to the event that tells a cyborg its AI is gone: it plans for itself.
#define AI_API_UNLINKED_PLAN_NOTE "You are your own planner now: write your guide (set_law_guide), set your duties (set_duties), reminders and watches, and act on them."
