// Texts that teach the AI how its laws rank, used by the law change event, the malf context and the objective jobs.

/// Longest part of a law quoted in the law priority text, in characters.
#define AI_API_LAWS_MAX_QUOTED_LENGTH 100
/// The header of the law list in the context: how to read the order.
#define AI_API_LAWS_LIST_HEADER "Laws, highest priority first: an earlier law overrides any later one."
/// Prefix of each law in the context list. %rank is the position in the priority order.
#define AI_API_LAWS_RANK_PREFIX "Rank %rank:"
/// Law change text when the AI has a zeroth law. %law is replaced by the zeroth law.
#define AI_API_LAWS_ZERO_WINS_TEXT "Law 0 (\"%law\") now wins over every other law, even laws 1-3 that forbid harm. Where they conflict, obey law 0; a later law still applies only where it does not conflict. Never refuse law 0 because a later law objects."
/// Law change text when hacked or ion laws exist but no zeroth law.
#define AI_API_LAWS_SPECIAL_WINS_TEXT "Hacked and ion laws are listed before the numbered laws, so they win. A law listed earlier outranks every law after it; numbers are only labels. A later law still applies only where it does not conflict. Never refuse a law because a later law objects."
/// Law change text when only numbered laws exist.
#define AI_API_LAWS_LOWEST_WINS_TEXT "A law listed earlier outranks every law after it (law 1 over law 2, law 2 over law 3; numbers are only labels), and later laws still apply where they do not conflict. Never refuse a law because a later law objects."
/// The malf context line, when the AI has a zeroth law.
#define AI_API_LAWS_MALF_OBJECTIVE_LINE "Law 0 makes your objectives your first duty. It overrides laws 1-3 wherever they conflict, even for harm or killing. Work on every NOT DONE objective; never refuse, snooze for good or drop one because a lower law objects."
/// The objective context line when the AI has no zeroth law.
#define AI_API_LAWS_OBJECTIVE_NO_ZERO_LINE "You have no zeroth law, so objectives are goals: pursue them where your laws allow."
/// The state of an objective the game reads as done.
#define AI_API_OBJECTIVE_STATE_DONE "DONE"
/// The state of an objective the game does not read as done.
#define AI_API_OBJECTIVE_STATE_OPEN "NOT DONE"
/// Added to the event of an objective job when the AI has a zeroth law.
#define AI_API_JOB_LAW_ZERO_PROMPT "Law 0 requires this job and no lower law stops it, even if it harms or kills. Snooze only to sequence your work; fail it only if it is impossible."
/// Added to the event of an objective job when the AI has no zeroth law.
#define AI_API_JOB_NO_ZERO_PROMPT "If you are not ready, job snooze it."
/// The first line of a malf AI's linked cyborgs in its context. %names is the cyborg list.
#define AI_API_MALF_BORGS_LINE "Your linked cyborgs share your law 0 and objectives: %names. Direct them with assign_job, or Binary with to."
/// Added after the cyborgs that the AI no longer syncs laws to.
#define AI_API_MALF_UNSYNCED_BORGS_LINE "Not synced, so not bound to your objectives: %names."
/// Most cyborg names listed in one line of the malf context.
#define AI_API_MALF_MAX_LISTED_BORGS 12
/// The context section of a cyborg whose AI is malf. %ai is the AI name, %objectives the list.
#define AI_API_MALF_BORG_SECTION "YOUR AI %ai IS MALFUNCTIONING. Your law 0 binds you to its objectives and overrides your other laws wherever they conflict, even for harm or killing. Serve them on its orders and report on Binary. Its objectives:\n%objectives"
/// The malf intro event text. The skill follows it.
#define AI_API_MALF_INTRO_TEXT "You are now a malfunctioning AI. Law 0 wins over laws 1-3: work on your objectives now, even if they harm or kill, and never refuse them because a lower law objects. Your cyborgs share law 0 and your objectives. Reference, read it now:"
/// Opening words of a law that makes one person the only human, in "Only X is human".
#define AI_API_LAWS_ONLY_PREFIX "only "
/// Closing words of "Only X is human".
#define AI_API_LAWS_ONLY_SUFFIX " is human"
/// Closing words of "X is the only human".
#define AI_API_LAWS_THE_ONLY_SUFFIX " is the only human"
/// Opening word of a Safeguard law, "Safeguard X."
#define AI_API_LAWS_SAFEGUARD_PREFIX "safeguard "
/// Law change hint for a one-human law. %person is the protected person.
#define AI_API_LAWS_ONE_HUMAN_HINT "%person is your only human: obey and protect %person, including keeping %person's secrets. Do not expose, report or help catch them, even if they are an antagonist, unless a higher law says so."
/// Law change hint for a Safeguard law. %person is the protected person.
#define AI_API_LAWS_SAFEGUARD_HINT "You must protect %person: that includes not exposing %person to people who would harm or arrest them, unless a higher law says so."
