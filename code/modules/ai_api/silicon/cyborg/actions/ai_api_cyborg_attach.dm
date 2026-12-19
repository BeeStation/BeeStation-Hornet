/// Gives a cyborg an API task controller. Returns it, the existing one if already attached, or null if the cyborg is gone.
/proc/ai_api_attach_cyborg_controller(mob/living/silicon/robot/borg)
	if(QDELETED(borg))
		return null
	if(istype(borg.ai_controller, /datum/ai_controller/ai_api_cyborg))
		return borg.ai_controller
	return new /datum/ai_controller/ai_api_cyborg(borg)

/// Removes the cyborg's API task controller, stopping any task without reporting it. Does nothing if it has none.
/proc/ai_api_detach_cyborg_controller(mob/living/silicon/robot/borg)
	if(QDELETED(borg) || !istype(borg.ai_controller, /datum/ai_controller/ai_api_cyborg))
		return
	qdel(borg.ai_controller)

/// Returns the API task controller of a cyborg, or null if it has none.
/proc/ai_api_get_cyborg_controller(mob/living/silicon/robot/borg)
	RETURN_TYPE(/datum/ai_controller/ai_api_cyborg)
	if(QDELETED(borg) || !istype(borg.ai_controller, /datum/ai_controller/ai_api_cyborg))
		return null
	return borg.ai_controller

/// Returns why a cyborg cannot act or move right now, or null if it can.
/proc/ai_api_cyborg_get_problem(mob/living/silicon/robot/borg)
	if(borg.client)
		return "A player has taken control of you."
	if(borg.stat == DEAD)
		return "You are dead. Nothing works until you are repaired and revived; ask your AI on binary."
	if(borg.stat != CONSCIOUS)
		return "You are unconscious. Wait to recover, or ask your AI on binary for help."
	if(borg.lockcharge)
		return "You are locked down. Only your AI or an admin can lift it; ask your AI on binary."
	if(!borg.cell || borg.cell.charge <= 0)
		return AI_API_BORG_NO_CHARGE_TEXT
	return null

/// Tells the cyborg's brain, if it has one, that its task finished. The brain reads it as an AI_API_EVENT_TOOL_DONE event.
/proc/ai_api_cyborg_task_finished(mob/living/silicon/robot/borg, result_text)
	if(QDELETED(borg) || !borg.ai_api_brain)
		return
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(borg)
	if(controller && !findtext(result_text, "You are at "))
		result_text = "[result_text] [controller.get_position_note()]" // Every finished task says where it left the cyborg.
	borg.ai_api_brain.queue_event(AI_API_EVENT_TOOL_DONE, result_text)
