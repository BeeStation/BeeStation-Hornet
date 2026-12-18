/**
 * What a cyborg contributes to the shared sight, control and interface tools.
 *
 * The same procs the AI answers (see awareness/ai_api_awareness_viewer.dm), with a cyborg's own rules:
 * it sees with its own eyes, and what stops it is its body: dead, stunned, locked down or out of charge.
 */

/mob/living/silicon/robot/ai_api_problem(need_eye = TRUE)
	if(stat == DEAD)
		return "You are dead."
	if(incapacitated)
		return "You are incapacitated."
	if(lockcharge)
		return "You are locked down."
	if(low_power_mode || !cell || cell.charge <= 0)
		return "You have no charge."
	if(!need_eye)
		return null
	if(!isturf(loc))
		return "You cannot see out from where you are."
	if(sight & BLIND)
		return "You cannot see."
	return null

/mob/living/silicon/robot/ai_api_control_problem(need_eye = TRUE)
	var/problem = ai_api_problem(need_eye)
	if(problem)
		return problem
	if(IsStun() || IsParalyzed())
		return "You are stunned."
	if(world.time <= next_click)
		return "You are acting too fast. Try again in a moment."
	next_click = world.time + AI_API_CONTROL_CLICK_DELAY
	return null

/mob/living/silicon/robot/ai_api_ui_problem()
	return ai_api_problem(need_eye = FALSE)

/mob/living/silicon/robot/ai_api_new_scan(interactable = FALSE)
	return interactable ? new /datum/ai_api_scan/cyborg/interactable : new /datum/ai_api_scan/cyborg

/mob/living/silicon/robot/ai_api_own_interfaces()
	var/list/own = list()
	if(modularInterface)
		own[AI_API_UI_OWN_TABLET] = modularInterface
	return own

/**
 * What a cyborg sees with its own eyes, instead of the camera net.
 *
 * A turf is visible if view() from the cyborg reaches it, which also respects darkness, blindness and walls.
 */
/datum/ai_api_scan/cyborg
	/// Assoc list of the turfs the cyborg sees to TRUE. Made on first use.
	var/list/visible_turfs

/datum/ai_api_scan/cyborg/can_see_turf(mob/living/silicon/viewer, turf/seen)
	if(!visible_turfs)
		visible_turfs = list()
		for(var/turf/in_view in view(AI_API_CYBORG_SIGHT_RANGE, viewer))
			visible_turfs[in_view] = TRUE
	return visible_turfs[seen]

/// A cyborg's scan that also reports closed doors and every other machine, since any of them may have an interface.
/datum/ai_api_scan/cyborg/interactable

/datum/ai_api_scan/cyborg/interactable/is_notable_object(atom/movable/thing)
	return istype(thing, /obj/machinery)
