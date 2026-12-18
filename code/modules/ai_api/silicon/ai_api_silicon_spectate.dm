/**
 * Lets ghosts watch what the Claude-controlled AI is looking at.
 *
 * A clientless AI has no player to log in, so nothing ever points a ghost at its camera eye:
 * - Observing an AI (observe verb or the lobby) sets the ghost's view to the AI mob, which sits in the core, so the
 *   ghost only ever sees the core. A human AI's eye does not help there either, so we ask the observed mob for the
 *   atom the observer should look through (get_observer_eye) and the AI answers with its eye while Claude plays it.
 * - Ghosts that orbit ("follow") the AI mob stay on the core, since the AI mob never moves. Whenever a ghost starts
 *   to orbit the AI, it is moved onto the eye mob instead, which follows the camera as the AI moves it.
 * - The eye mob is only drawn for ghosts while it has the observer invisibility level. The AI sets that when a player
 *   logs in and removes it when they log out, so we set it again when the brain attaches.
 */

/// Returns the atom an observer of this mob should view through. Mobs are watched from their own location.
/mob/proc/get_observer_eye()
	return src

/// While Claude plays the AI, observers look through the camera eye.
/mob/living/silicon/ai/get_observer_eye()
	if(ai_api_brain && !QDELETED(eyeobj))
		return eyeobj
	return ..()

/// Makes the eye visible to ghosts and starts moving ghosts that orbit the AI onto the eye.
/datum/ai_api_brain/ai/register_pawn_signals(mob/living/silicon/silicon_pawn)
	. = ..()
	var/mob/living/silicon/ai/ai_pawn = silicon_pawn
	if(!istype(ai_pawn))
		return
	if(ai_pawn.stat != DEAD)
		ai_pawn.set_eyeobj_visible(TRUE)
	RegisterSignal(ai_pawn, COMSIG_ATOM_ORBIT_BEGIN, PROC_REF(on_observer_orbit))

/// Stops moving orbiting ghosts onto the eye.
/datum/ai_api_brain/ai/unregister_pawn_signals(mob/living/silicon/silicon_pawn)
	. = ..()
	UnregisterSignal(silicon_pawn, COMSIG_ATOM_ORBIT_BEGIN)

/// A ghost started to orbit the AI. The orbit is not finished yet, so move the ghost next tick.
/datum/ai_api_brain/ai/proc/on_observer_orbit(datum/source, atom/movable/orbiter)
	SIGNAL_HANDLER
	if(!isobserver(orbiter))
		return
	addtimer(CALLBACK(src, PROC_REF(send_observers_to_eye)), 1)

/// Moves every ghost orbiting the AI onto its camera eye, as the AI does when a player logs in.
/datum/ai_api_brain/ai/proc/send_observers_to_eye()
	var/mob/living/silicon/ai/ai_pawn = pawn
	if(!istype(ai_pawn) || QDELETED(ai_pawn.eyeobj))
		return
	ai_pawn.transfer_observers_to(ai_pawn.eyeobj)
