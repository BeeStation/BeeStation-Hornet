/**
 * What a Claude cyborg does about its AI coming and going.
 *
 * The cyborg watches its connected AI. When that AI dies, is destroyed, is put in an intelliCard, or the cyborg is
 * unlinked (law change, emag, cut wire), it gets one event and works self-directed. When an AI links, it gets one
 * event naming that AI and whether Claude or a human player plays it. Death and movement use the game's own signals;
 * the link change uses COMSIG_AI_API_ROBOT_AI_CHANGED. A poll each brain tick catches what no signal reports, such as a revival.
 */
/datum/ai_api_brain/cyborg
	/// Weak reference to the AI the cyborg last had a working link to, or null if it never had one.
	var/datum/weakref/known_ai_ref
	/// Why the cyborg has no working AI (one of AI_API_CYBORG_AI_LOSS_*), or "" while it has one.
	var/ai_loss_reason = ""
	/// Weak reference to the AI whose death and movement signals this brain listens to.
	var/datum/weakref/watched_ai_ref

/datum/ai_api_brain/cyborg/register_pawn_signals(mob/living/silicon/silicon_pawn)
	. = ..()
	var/mob/living/silicon/robot/robot_pawn = silicon_pawn
	RegisterSignal(robot_pawn, COMSIG_AI_API_ROBOT_AI_CHANGED, PROC_REF(on_ai_link_changed))
	watch_ai(robot_pawn.connected_ai)
	ai_loss_reason = get_ai_loss_reason() // Silent: the first state is described by the context block.
	self_directed = !!ai_loss_reason
	if(!ai_loss_reason)
		known_ai_ref = WEAKREF(robot_pawn.connected_ai)

/datum/ai_api_brain/cyborg/unregister_pawn_signals(mob/living/silicon/silicon_pawn)
	. = ..()
	UnregisterSignal(silicon_pawn, COMSIG_AI_API_ROBOT_AI_CHANGED)
	watch_ai(null)

/// Starts listening to the AI for its death and for being carded, and stops listening to the previous one.
/datum/ai_api_brain/cyborg/proc/watch_ai(mob/living/silicon/ai/new_ai)
	var/mob/living/silicon/ai/old_ai = watched_ai_ref?.resolve()
	if(old_ai == new_ai)
		return
	if(old_ai && !QDELETED(old_ai))
		UnregisterSignal(old_ai, list(COMSIG_LIVING_DEATH, COMSIG_MOVABLE_MOVED))
	watched_ai_ref = new_ai ? WEAKREF(new_ai) : null
	if(new_ai)
		RegisterSignals(new_ai, list(COMSIG_LIVING_DEATH, COMSIG_MOVABLE_MOVED), PROC_REF(on_watched_ai_changed))

/// The cyborg's link was set or cut.
/datum/ai_api_brain/cyborg/proc/on_ai_link_changed(datum/source, mob/living/silicon/ai/old_ai)
	SIGNAL_HANDLER
	var/mob/living/silicon/robot/robot_pawn = pawn
	watch_ai(robot_pawn.connected_ai)
	refresh_ai_link()

/// The linked AI died or moved (into an intelliCard, or out of one).
/datum/ai_api_brain/cyborg/proc/on_watched_ai_changed(datum/source)
	SIGNAL_HANDLER
	refresh_ai_link()

/// Returns why the cyborg has no working AI, or "" if it has one.
/datum/ai_api_brain/cyborg/proc/get_ai_loss_reason()
	var/mob/living/silicon/robot/robot_pawn = pawn
	var/mob/living/silicon/ai/linked_ai = robot_pawn.connected_ai
	if(!linked_ai)
		return get_unlinked_reason()
	if(QDELETED(linked_ai))
		return AI_API_CYBORG_AI_LOSS_DESTROYED
	if(linked_ai.stat == DEAD)
		return AI_API_CYBORG_AI_LOSS_DEAD
	if(istype(linked_ai.loc, /obj/item/aicard))
		return AI_API_CYBORG_AI_LOSS_CARDED
	return ""

/// Returns the reason for a cyborg with no linked AI: destroyed if the AI it knew is gone, else unlinked.
/datum/ai_api_brain/cyborg/proc/get_unlinked_reason()
	if(!known_ai_ref)
		return AI_API_CYBORG_AI_LOSS_UNLINKED
	var/mob/living/silicon/ai/known_ai = known_ai_ref.resolve()
	return (!known_ai || QDELETED(known_ai)) ? AI_API_CYBORG_AI_LOSS_DESTROYED : AI_API_CYBORG_AI_LOSS_UNLINKED

/// Compares the cyborg's AI link with what it last knew, and gives the cyborg one event when it lost its AI or got one.
/datum/ai_api_brain/cyborg/proc/refresh_ai_link()
	var/mob/living/silicon/robot/robot_pawn = pawn
	if(!istype(robot_pawn))
		return
	var/new_reason = get_ai_loss_reason()
	if(new_reason)
		note_ai_lost(new_reason)
		return
	var/mob/living/silicon/ai/linked_ai = robot_pawn.connected_ai
	if(!ai_loss_reason && linked_ai == known_ai_ref?.resolve())
		return
	ai_loss_reason = ""
	self_directed = FALSE
	known_ai_ref = WEAKREF(linked_ai)
	var/ai_name = escape_untrusted_text(linked_ai.real_name, AI_API_SILICON_MAX_NAME_LENGTH)
	queue_event(AI_API_EVENT_SYSTEM, replacetext(replacetext(AI_API_CYBORG_AI_LINKED_EVENT, "%name", ai_name), "%kind", get_linked_ai_kind(linked_ai)))

/// Switches the cyborg to self-directed work, and tells it so the first time it loses its AI.
/datum/ai_api_brain/cyborg/proc/note_ai_lost(reason)
	var/was_working = !ai_loss_reason
	ai_loss_reason = reason
	self_directed = TRUE
	if(was_working)
		queue_event(AI_API_EVENT_SYSTEM, "[replacetext(AI_API_CYBORG_AI_LOST_EVENT, "%s", reason)] [AI_API_UNLINKED_PLAN_NOTE]")

/// Returns whether a Claude brain or a human player plays the AI.
/datum/ai_api_brain/cyborg/proc/get_linked_ai_kind(mob/living/silicon/ai/linked_ai)
	return linked_ai.get_ai_api_brain() ? AI_API_CYBORG_AI_KIND_CLAUDE : AI_API_CYBORG_AI_KIND_HUMAN

/// Returns TRUE if the speaker is the AI this cyborg is linked to, so what it says on Binary is an order. Used by the event priority code.
/datum/ai_api_brain/cyborg/proc/is_order_from_linked_ai(mob/speaker)
	if(!speaker || ai_loss_reason)
		return FALSE
	return is_from_connected_ai(speaker)

/// Returns the AI line of the cyborg's context block, with its master when its laws name one.
/datum/ai_api_brain/cyborg/proc/get_ai_context_line()
	var/mob/living/silicon/robot/robot_pawn = pawn
	var/mob/living/silicon/ai/linked_ai = robot_pawn.connected_ai
	if(!linked_ai)
		var/base_text = ai_loss_reason == AI_API_CYBORG_AI_LOSS_DESTROYED ? AI_API_CYBORG_NO_AI_TEXT : AI_API_CYBORG_UNLINKED_TEXT
		return trim("[base_text] [get_master_text()]")
	if(ai_loss_reason)
		return AI_API_CYBORG_NO_AI_TEXT
	var/ai_kind = get_linked_ai_kind(linked_ai)
	var/ai_name = escape_untrusted_text(linked_ai.real_name, AI_API_SILICON_MAX_NAME_LENGTH)
	var/line = replacetext(replacetext(robot_pawn.lawupdate ? AI_API_CYBORG_AI_TEXT : AI_API_CYBORG_AI_UNSYNCED_TEXT, "%name", ai_name), "%kind", ai_kind)
	if(ai_kind == AI_API_CYBORG_AI_KIND_HUMAN)
		line += AI_API_CYBORG_HUMAN_AI_NOTE
	if(!robot_pawn.lawupdate)
		line += AI_API_CYBORG_LAWSYNC_OFF_TEXT
	return line

/// Returns the line that names the cyborg's master when it has a zeroth law (an emag's "X is your master"), else "".
/datum/ai_api_brain/cyborg/proc/get_master_text()
	var/mob/living/silicon/robot/robot_pawn = pawn
	var/zeroth_law = robot_pawn.laws?.zeroth
	if(!istext(zeroth_law) || !length(zeroth_law))
		return ""
	return replacetext(AI_API_CYBORG_MASTER_TEXT, "%s", escape_untrusted_text(zeroth_law, AI_API_SILICON_MAX_NAME_LENGTH * 3))
