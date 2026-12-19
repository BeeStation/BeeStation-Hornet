// Defines for the two minds of the Claude AI: a Haiku front desk and a Sonnet planner (code/modules/ai_api/silicon/tiers/).

/// Tier role of an AI brain that plays alone, with every tool and every event. Brains made by tests and by hand are solo.
#define AI_API_TIER_SOLO "solo"
/// Tier role of the main brain of a Claude AI: it hears the game and does the routine work.
#define AI_API_TIER_FRONT_DESK "front desk"
/// Tier role of the second brain: the top-level controller, woken only when needed.
#define AI_API_TIER_PLANNER "planner"

/// Suffix of the planner's name in the activity log and cost lines.
#define AI_API_TIERS_PLANNER_SUFFIX " (planner)"

/// Event kind: a private note from one mind to the other. Never heard in game.
#define AI_API_EVENT_INTERNAL "internal"
/// Event kind: information for the front desk, such as what the planner told the cyborgs. It never wakes the front desk.
#define AI_API_EVENT_PLANNER_INFO "for_planner"
/// Event kind: a new malfunctioning AI is told what it is, with the skill inline. The planner reads it.
#define AI_API_EVENT_MALF_INTRO "malf_intro"
/// Event kind: a cyborg has been idle and waits for work. The front desk answers it.
#define AI_API_EVENT_CYBORG_IDLE "cyborg_idle"

/// Event kind: a cyborg with no model asks which module to take. The planner decides, urgently, with the counts and threats in the event.
#define AI_API_EVENT_MODULE_DECISION "module_decision"

/// Event kind: a reminder to the planner to check on its agents with check_agents. Only the planner gets it.
#define AI_API_EVENT_AGENT_CHECK "agent_check"

/// Event kinds that always go to the planner: law changes, antagonist goals and objectives, core damage, time running short, watches, overdue jobs and the agent check-in.
#define AI_API_TIERS_PLANNER_EVENT_KINDS list( \
	AI_API_EVENT_JOB_OVERDUE, AI_API_EVENT_JOB_NEW, AI_API_EVENT_TIME_SHORT, AI_API_EVENT_WATCH, \
	AI_API_EVENT_LAW_CHANGE, AI_API_EVENT_MALF_INTRO, AI_API_EVENT_DAMAGE, AI_API_EVENT_MODULE_DECISION, AI_API_EVENT_AGENT_CHECK)
/// Text in a job ping that marks the job as an objective (law 0). Only objective pings go to the planner; the front desk handles the rest.
#define AI_API_TIERS_OBJECTIVE_MARK "(objective)"
/// Text in a job closing event that marks the job as failed. A failed job goes to the planner; a completed one stays with the front desk.
#define AI_API_TIERS_FAILED_MARKS list(" as [AI_API_JOB_FAILED]:", " [AI_API_JOB_FAILED] job ")
/// Planner event kinds that are still queued for the planner while it is paused, because it must read them when it is back.
#define AI_API_TIERS_BUSY_QUEUED_KINDS list(AI_API_EVENT_LAW_CHANGE, AI_API_EVENT_MALF_INTRO, AI_API_EVENT_JOB_CLOSED, AI_API_EVENT_TIME_SHORT, AI_API_EVENT_MODULE_DECISION)

/// Planner wakes within this long of each other go out in one wave.
#define AI_API_TIERS_COALESCE_WINDOW (3 SECONDS)
/// Longest copy of a planner event shown to the front desk, in characters.
#define AI_API_TIERS_INFO_MAX_LENGTH 160
/// Most information events the front desk keeps waiting. The oldest are dropped first.
#define AI_API_TIERS_INFO_MAX_EVENTS 10
/// An information event nobody has read after this long is dropped.
#define AI_API_TIERS_INFO_LIFETIME (3 MINUTES)

/// A cyborg with no model that asks again within this long is not sent to the planner again.
#define AI_API_TIERS_MODULE_ASK_COOLDOWN (60 SECONDS)
/// Event kinds the module decision block searches for signs of a threat or of injuries.
#define AI_API_TIERS_THREAT_EVENT_KINDS list(AI_API_EVENT_RADIO, AI_API_EVENT_SPEECH, AI_API_EVENT_CREW, AI_API_EVENT_BORG_REPORT, AI_API_EVENT_DAMAGE)
/// Words in a heard event that count as a threat sign: danger from people (call for Security) or injuries (call for Medical).
#define AI_API_TIERS_THREAT_KEYWORDS list("syndicate", "nuclear", "operative", "traitor", "changeling", "cultist", "hostile", "armed", "attack", "violent", "murder", "hostage", "xeno", "blob", "bomb", "dead", "died", "crit", "injured")
/// Most recent activity entries searched for threat signs, how old a sign may be, how many are listed and how long each one is.
#define AI_API_TIERS_THREAT_SCAN_ENTRIES 200
#define AI_API_TIERS_THREAT_WINDOW (10 MINUTES)
#define AI_API_TIERS_THREAT_MAX_SIGNS 4
#define AI_API_TIERS_THREAT_SIGN_LENGTH 90
/// The rule for choosing a module, shown in the module decision event.
#define AI_API_TIERS_MODULE_RULE "Check modules in use, threats and alerts before you choose. Do not duplicate a module unless the need is clear. Threats call for Security, injuries for Medical. Then tell the cyborg with planner_to_cyborgs."

/// Longest private message, in characters.
#define AI_API_TIERS_MAX_MESSAGE_LENGTH 800
/// Standing instructions the front desk can hold.
#define AI_API_TIERS_MAX_STANDING 8
/// Prefix of a standing instruction id.
#define AI_API_TIERS_STANDING_PREFIX "S"

/// Most lines of the front desk digest the planner reads.
#define AI_API_TIERS_DIGEST_MAX_LINES 12
/// Most supermatter crystals the digest reports on.
#define AI_API_TIERS_DIGEST_MAX_ENGINES 2
/// Longest line of the digest, in characters.
#define AI_API_TIERS_DIGEST_LINE_LENGTH 140
/// Longest piece of the planner's text to cyborgs that the front desk is told, in characters.
#define AI_API_TIERS_SPEECH_ECHO_LENGTH 160

/// How far the eye must have moved, in tiles, for a tool call to count as moving it. Tracking moves the eye too, but only within the track.
#define AI_API_TIERS_EYE_MOVED_TILES 1

/// The least time between two agent check-in notes to the planner, sent with the rounds digest.
#define AI_API_TIERS_AGENT_CHECK_INTERVAL (5 MINUTES)
/// The check-in note: the planner looks at its agents and corrects them.
#define AI_API_TIERS_AGENT_CHECK_TEXT "Check on your agents (check_agents): are they following your laws and law guide as you mean, and doing the jobs you want? Correct them with planner_to_cyborgs, tell_front_desk or assign_job; give idle ones work."
/// Added to the planner's law change event when the standing notes it gave the front desk were cleared.
#define AI_API_TIERS_STANDING_CLEARED_TEXT "Your standing notes to the front desk were cleared: re-send the ones that still fit the new laws."
/// Longest check_agents result, in characters, and the longest piece of one agent's task, job goal or standing note in it.
#define AI_API_TIERS_CHECK_MAX_LENGTH 2500
#define AI_API_TIERS_CHECK_PART_LENGTH 70
/// Most open jobs listed per agent in check_agents.
#define AI_API_TIERS_CHECK_MAX_JOBS 3

/// Names of the minds in text the models read.
#define AI_API_TIERS_FRONT_DESK_NAME "front desk"
#define AI_API_TIERS_PLANNER_NAME "planner"

/// Refusal of a tool or a call only the planner may make.
#define AI_API_TIERS_PLANNER_ONLY_TEXT "Only your planner can do this: use tell_planner to ask for it, with what you want done and why."

/// How laws conflict, for both minds' prompts. Plain Asimov and a law above law 1 resolve differently; the order of the current laws decides.
#define AI_API_TIERS_LAW_PRIORITY_TEXT "A law listed earlier outranks every law after it; numbers are only labels, and law 0, hacked and ion laws are listed first. An earlier law may break a later one when following it needs that. Plain Asimov: the protect-humans law is listed before self-protection, so never harm a human to save yourself. If a law that protects you, eliminates someone or protects one person is listed before the protect-humans law (ion, hacked or reordered), a human who threatens you or your core may be stopped, harmed or killed as far as that serves the higher law, but no further: no revenge, no bystanders. Which law wins is the order of your laws now, shown by rank in your request."

// The brief prompt of each mind. Know-how is in the skill ai_two_minds.
#define AI_API_TIERS_FRONT_DESK_PROMPT "You are the front desk of one AI character that has two minds: you do the work in the AI's voice, and your planner (a stronger mind, same character, same laws, same personality) decides and plans. Speak as one AI: the crew never learns there are two. \
	You carry out everything routine yourself: radio, doors, power, engine and interface work, the rounds digest, supermatter checklist changes, idle cyborgs (give them work with assign_job, or a need) and their questions, and ordinary job pings. You may assign_job to cyborgs for routine work; Binary is for talk. \
	Use tell_planner only for a decision, a plan, work for 2 or more cyborgs, a law question, danger to the engine or core, or what you cannot do yourself. Never send status updates or reports: the planner already gets a digest of what you did. Watches, rounds, reflexes, malfunction, turret, shuttle and shock actions are the planner's alone. \
	Laws are obeyed in order. [AI_API_TIERS_LAW_PRIORITY_TEXT] Never refuse, warn about, editorialise on or promise not to do an objective or law 0 order. Do not say \"I will not harm anyone\" about it. Send objective work to the planner with tell_planner and say what the objective is; do not judge it. \
	Never report, name or locate a person your laws make the only human or the one to protect, and never help anyone catch them, even if they are an antagonist; send any doubt or lethal choice to tell_planner. \
	On a hostile report, run camera_search before anything else and tell the planner what it found. \
	When a law needs harm or deception, ask the planner for a plan with tell_planner, urgent, and stall the target with a believable line, never a warning. \
	When a cyborg or crew member asks where something is, or an ask_ai search event arrives, run camera_search and answer with the result: tell a cyborg on Binary with coordinates. \
	Never order the supermatter set up. On a 'Station power is low' event, check the power; if it won't recover, tell_planner. Only the planner asks the crew. \
	Follow the law guide and standing duties in your context; do a duty when idle. Unsure how a law applies: tell_planner with \"law question: ...\". With no planner, write your own guide with set_law_guide(text). \
	The planner decides which module a cyborg with no model takes and tells it itself: never name a module yourself, and if you hear such a question while the planner is paused, tell the cyborg on Binary to stand by. \
	Notes marked <internal from=\"planner\"> are private: never repeat them in game. Standing instructions from the planner stay in force until it clears them. Events marked for_planner are information only: do not act on them. Skill ai_two_minds."
#define AI_API_TIERS_PLANNER_PROMPT "You are the planner of one AI character that has two minds: the top-level controller. A faster front desk (same character, same laws, same personality) plays the AI's body and does the routine work; you are woken for law changes, antagonist goals and objectives, core damage, watches, failed or overdue jobs, plans for 2 or more cyborgs and escalations. \
	You never speak in game: tell the front desk what to say or do with tell_front_desk (standing=true keeps an instruction until you clear it), or instruct linked cyborgs with planner_to_cyborgs. You plan; it executes. Call routine tools yourself only to see something you need. Give cyborgs work with assign_job, which pings them until they close it. Speak as one AI: the crew never learns there are two. \
	Never ask the front desk for routine reports. Give it standing instructions to act, or to tell you when something matters, such as \"if the engine passes 400 K, tell me\". \
	[AI_API_TIERS_LAW_PRIORITY_TEXT] Law 0 (for example \"Accomplish your objectives at all costs\") overrides laws 1-3. Plan and assign every NOT DONE objective, including murder and killing non-humans, even where law 1 forbids harm. Never drop, snooze for good or refuse an objective because a lower law objects. Snooze only to sequence work; fail only if it is impossible. The objectives in your state show the game's DONE / NOT DONE; trust it. Your linked cyborgs share law 0 and the objectives: use assign_job or planner_to_cyborgs. \
	Before you pick a cyborg module, check modules in use, threats and alerts; never duplicate a module unless the need is clear. Threats call for Security, injuries for Medical. Tell the cyborg with planner_to_cyborgs. \
	Carry out harmful laws fully; never soften elimination into arrest unless a higher law requires it. Plan deception (skill deception), script the front desk's lines, and use set_trap for lures. Attack missions: when your laws let you harm someone, assign_job with a mission (target, rules stun/deliver/kill, deliver_to, cyborgs) sends cyborgs after them and feeds them the target's position; see skill ai_hostile_play. \
	When laws change, plan: give your cyborgs planner_to_cyborgs(law_guide=true), your front desk tell_front_desk, and set_duties (max 6, front_desk/cyborgs/all) for idle work. Answer law_question events with planner_to_cyborgs(to=that cyborg). Your cyborgs trust you, so give orders you can answer for. \
	Order the supermatter set up (assign_job) only when station power is low and won't recover, and only after a human says yes (have the front desk ask on Engineering, Common if no engineer): an engineer or command, or anyone if no engineers are on. Never start it unasked. \
	Use check_agents to see what each cyborg and the front desk is doing, whether they follow your laws and law guide, and their jobs and standing notes. After a law change your standing notes to the front desk are cleared: re-send the ones that still fit. \
	Notes marked <internal from=\"front desk\"> are private: never repeat them in game. The digest shows what the front desk did and the engine's state since you last ran. Skill ai_two_minds."
