/// Calls the emergency shuttle with the same checks as the AI's call shuttle button.
/datum/ai_api_tool/awareness/control/call_shuttle
	name = "call_shuttle"
	description = "Call the emergency shuttle, as the AI's call shuttle button does. Needs a clear reason of at least a short sentence. Fails while the shuttle is refuelling or already called. The whole station is told, so only do it for a real emergency."

/datum/ai_api_tool/awareness/control/call_shuttle/build_input_schema()
	return make_schema(list("reason" = text_property("The nature of the emergency.", AI_API_CONTROL_MAX_REASON_LENGTH)), list("reason"))

/datum/ai_api_tool/awareness/control/call_shuttle/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/reason = get_text_arg(input, "reason", AI_API_CONTROL_MAX_REASON_LENGTH)
	if(reason)
		reason = trim(strip_html_simple(reason, AI_API_CONTROL_MAX_REASON_LENGTH + 1))
	if(length(reason) < CALL_SHUTTLE_REASON_LENGTH)
		return error("\"reason\" is missing or too short or long. Give the nature of the emergency in [CALL_SHUTTLE_REASON_LENGTH] to [AI_API_CONTROL_MAX_REASON_LENGTH] characters.")
	var/problem = get_problem(ai, FALSE)
	if(!problem && ai.control_disabled)
		problem = "Your wireless control is disabled, so you cannot call the shuttle. Ask someone to re-enable it."
	if(problem)
		return error(problem)
	var/can_evac_or_fail_reason = SSshuttle.canEvac(ai)
	if(can_evac_or_fail_reason != TRUE)
		return error("[can_evac_or_fail_reason]")
	SSshuttle.requestEvac(ai, reason)
	if(SSshuttle.emergency?.mode != SHUTTLE_CALL)
		return error("The shuttle call did not go through. It may be refused for now; try again later.")
	for(var/obj/machinery/computer/communications/console in GLOB.shuttle_caller_list)
		console.post_status("shuttle")
	return success("The emergency shuttle is called.")

/// Recalls the emergency shuttle with the AI's recall command, if the AI has it.
/datum/ai_api_tool/awareness/control/cancel_shuttle
	name = "cancel_shuttle"
	description = "Recall the emergency shuttle, if you have the recall command and the shuttle can still be recalled."

/datum/ai_api_tool/awareness/control/cancel_shuttle/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_problem(ai, FALSE)
	if(!problem && ai.control_disabled)
		problem = "Your wireless control is disabled."
	if(!problem && !(/mob/living/silicon/ai/proc/ai_cancel_call in ai.verbs))
		problem = "You have no way to recall the shuttle: you lack the recall command."
	if(problem)
		return error(problem)
	if(SSshuttle.emergency?.mode != SHUTTLE_CALL)
		return error("The shuttle is not on its way, so there is nothing to recall.")
	ai.ai_cancel_call()
	if(SSshuttle.emergency?.mode == SHUTTLE_CALL)
		return error("The shuttle cannot be recalled now. It may be too late or the recall is blocked.")
	return success("The shuttle is recalled.")
