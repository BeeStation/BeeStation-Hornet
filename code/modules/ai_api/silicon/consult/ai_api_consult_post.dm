/**
 * Posts a question to deadchat for a silicon and opens the request for its replies.
 *
 * Returns the text for the bot. Tools and the automatic retry both use it.
 * Set retry_after to ask once more later if nobody is there or nobody answers.
 */
/proc/ai_api_consult_post(datum/ai_api_brain/silicon/brain, question, wait, retry_after)
	if(!ai_api_count_deadchat_listeners())
		if(retry_after)
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_consult_retry), WEAKREF(brain), question), retry_after SECONDS)
			return "[AI_API_CONSULT_NOBODY] I will ask again in [retry_after] seconds if anyone is there."
		return AI_API_CONSULT_NOBODY
	GLOB.ai_api_consult_next_allowed[brain] = world.time + AI_API_CONSULT_COOLDOWN
	new /datum/ai_api_consult_request(brain, wait, question, retry_after)
	var/mob/living/silicon/asker = brain.pawn
	deadchat_broadcast(" asks deadchat: [html_encode(question)]", span_name("[asker.real_name]"), asker)
	return "Asked deadchat. The ghosts' replies arrive as one event in up to [wait] seconds, sooner if [AI_API_CONSULT_MAX_REPLIES] come. Carry on meanwhile."

/// Asks a question again after a retry delay, once. Does nothing if the bot is gone, busy or still has nobody to ask.
/proc/ai_api_consult_retry(datum/weakref/brain_ref, question)
	var/datum/ai_api_brain/silicon/brain = brain_ref?.resolve()
	if(!brain || !istype(brain.pawn, /mob/living/silicon) || !CONFIG_GET(flag/ai_api_ask_deadchat))
		return
	if(GLOB.ai_api_consult_requests[brain] || GLOB.ai_api_consult_next_allowed[brain] > world.time)
		return
	if(!ai_api_count_deadchat_listeners())
		brain.queue_event(AI_API_EVENT_DEADCHAT, "<deadchat_replies>[AI_API_CONSULT_NOBODY]</deadchat_replies>")
		return
	ai_api_consult_post(brain, question, AI_API_CONSULT_DEFAULT_WAIT, null)
