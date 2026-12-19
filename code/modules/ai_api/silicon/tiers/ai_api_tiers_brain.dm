/**
 * The two minds of the Claude AI.
 *
 * One AI character is played by two brains on the same mob and eye. The front desk is the AI's main brain: it hears the
 * game and does the routine work on a cheap model. The planner is a second brain on the same pawn, on the stronger model,
 * woken only for polls, watches, jobs, law changes and escalations (routing: ai_api_tiers_routing.dm).
 *
 * The planner does not register pawn signals and hears nothing from the game itself. Jobs, watches, reflexes and listeners
 * are one set shared by both, owned by the front desk, so the controls and the kill switch see one AI.
 * A brain made by hand (and by tests) is solo: it has every tool and every event and no planner.
 */
/datum/ai_api_brain/ai
	/// AI_API_TIER_*: which mind this brain is.
	var/tier_role = AI_API_TIER_SOLO
	/// The second brain of this AI. Only the front desk has one.
	var/datum/ai_api_brain/ai/planner/planner

/// The planner: the top-level mind. It shares the AI mob with the front desk that made it.
/datum/ai_api_brain/ai/planner
	tier_role = AI_API_TIER_PLANNER
	/// The front desk brain that owns the shared state. The brain that every game hook is registered on.
	var/datum/ai_api_brain/ai/front_desk
	/// TRUE while attaching, so the events the attach queues for a new brain are not sent to the planner.
	var/suppress_events = FALSE

/// Returns a new brain for a Claude AI with both minds. Use it wherever a Claude AI is given a brain, then call attach() on it.
/proc/ai_api_new_claude_ai_brain()
	var/datum/ai_api_brain/ai/front_desk = new
	front_desk.tier_role = AI_API_TIER_FRONT_DESK
	return front_desk

/// Returns the brain that owns the state both minds share: the front desk, or the brain itself when it plays alone.
/datum/ai_api_brain/ai/proc/get_primary()
	RETURN_TYPE(/datum/ai_api_brain/ai)
	return src

/datum/ai_api_brain/ai/planner/get_primary()
	RETURN_TYPE(/datum/ai_api_brain/ai)
	return front_desk || src

/// Returns the brain of the mind called role (AI_API_TIER_*), or null if this AI has no such mind.
/datum/ai_api_brain/ai/proc/get_mind(role)
	var/datum/ai_api_brain/ai/primary = get_primary()
	if(role == AI_API_TIER_PLANNER)
		return primary.planner
	return role == AI_API_TIER_FRONT_DESK ? primary : null

/// Returns the other mind of this AI, or null when it plays alone.
/datum/ai_api_brain/ai/proc/get_other_mind()
	return get_mind(tier_role == AI_API_TIER_PLANNER ? AI_API_TIER_FRONT_DESK : AI_API_TIER_PLANNER)

/// Returns the name of this mind in text the models read.
/datum/ai_api_brain/ai/proc/get_mind_name()
	return tier_role == AI_API_TIER_PLANNER ? AI_API_TIERS_PLANNER_NAME : AI_API_TIERS_FRONT_DESK_NAME

/// The front desk is the model the cyborgs use, to keep the routine work cheap. The planner is the AI's own model.
/datum/ai_api_brain/ai/get_model()
	if(tier_role == AI_API_TIER_FRONT_DESK)
		return SSai_api.cyborg_model
	return ..()

/// The front desk does short, simple work, like a cyborg.
/datum/ai_api_brain/ai/get_effort()
	if(tier_role == AI_API_TIER_FRONT_DESK)
		return CONFIG_GET(string/ai_api_cyborg_effort)
	return ..()

/// Gives the AI mob its brain and the signals the front desk listens to.
/datum/ai_api_brain/ai/proc/bind_to_pawn(mob/living/silicon/ai/ai_pawn)
	ai_pawn.ai_api_brain = src
	rename_pawn(ai_pawn)
	source_name = ai_pawn.real_name
	register_pawn_signals(ai_pawn)
	register_crew_watch()

/// Lets go of everything bind_to_pawn() took.
/datum/ai_api_brain/ai/proc/release_pawn(mob/living/silicon/ai/ai_pawn)
	unregister_pawn_signals(ai_pawn)
	unregister_crew_watch()
	clear_intercom_taps() // Puts tapped intercoms back as they were.
	REMOVE_TRAIT(ai_pawn, TRAIT_PRESERVE_UI_WITHOUT_CLIENT, AI_API_UI_TRAIT_SOURCE)
	ai_pawn.ai_api_brain = null

/// Makes the planner of this AI and attaches it to the same mob.
/datum/ai_api_brain/ai/proc/start_planner(mob/living/silicon/ai/ai_pawn)
	planner = new
	planner.front_desk = src
	planner.attach(ai_pawn)

/// Detaches and deletes the planner, if there is one. Safe to call twice.
/datum/ai_api_brain/ai/proc/end_planner(reason)
	var/datum/ai_api_brain/ai/planner/old_planner = planner
	planner = null
	if(!old_planner)
		return
	old_planner.detach(reason)
	qdel(old_planner)

/datum/ai_api_brain/ai/Destroy()
	end_planner("the front desk was deleted")
	return ..()

/// The planner does not hear the game or bind the mob: it only remembers whose body it thinks with.
/datum/ai_api_brain/ai/planner/bind_to_pawn(mob/living/silicon/ai/ai_pawn)
	source_name = "[ai_pawn.real_name][AI_API_TIERS_PLANNER_SUFFIX]"

/datum/ai_api_brain/ai/planner/release_pawn(mob/living/silicon/ai/ai_pawn)
	return

/// Shares the state of the front desk, so a job, watch, reflex or listener means the same to both minds. The sets stay owned by the front desk.
/datum/ai_api_brain/ai/planner/proc/share_state()
	listeners = front_desk.listeners
	watch_set = front_desk.get_watches()
	jobs = front_desk.get_jobs()
	reflex_set = front_desk.get_reflexes()

/// Lets go of the shared sets, which are not the planner's to clear or delete.
/datum/ai_api_brain/ai/planner/proc/unshare_state()
	listeners = list()
	watch_set = null
	jobs = null
	reflex_set = null

/datum/ai_api_brain/ai/planner/attach(mob/living/new_pawn)
	share_state()
	suppress_events = TRUE
	. = ..()
	suppress_events = FALSE

/datum/ai_api_brain/ai/planner/detach(reason)
	unshare_state()
	return ..()

/datum/ai_api_brain/ai/planner/Destroy()
	unshare_state()
	if(front_desk?.planner == src)
		front_desk.planner = null
	front_desk = null
	return ..()

/// The planner thinks only while the front desk does: when the AI is dead or a player has it, both stop.
/datum/ai_api_brain/ai/planner/can_act()
	return ..() && !QDELETED(front_desk)

/// Returns TRUE if the planner can take a request now: attached and not paused.
/datum/ai_api_brain/ai/planner/proc/is_available()
	return is_attached() && !paused

/// The front desk is told once that the planner is busy, so it keeps the station safe within its own tools.
/datum/ai_api_brain/ai/planner/pause(reason)
	. = ..()
	front_desk?.note_planner_busy()

/datum/ai_api_brain/ai/planner/try_resume()
	. = ..()
	if(.)
		front_desk?.note_planner_back()

/// Follows the front desk when the AI moves to another body (a malfunctioning AI shunting).
/datum/ai_api_brain/ai/planner/proc/follow_pawn(mob/living/silicon/ai/new_pawn)
	if(pawn)
		UnregisterSignal(pawn, COMSIG_QDELETING)
	pawn = new_pawn
	RegisterSignal(new_pawn, COMSIG_QDELETING, PROC_REF(on_pawn_qdeleting))
	bind_to_pawn(new_pawn)
