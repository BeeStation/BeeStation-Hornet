/// Bots that have an open ask_deadchat request, by brain. A bot has at most one.
GLOBAL_LIST_EMPTY(ai_api_consult_requests)
/// World time before which a bot may not ask deadchat again, by brain.
GLOBAL_LIST_EMPTY(ai_api_consult_next_allowed)

/**
 * One question a silicon has put to deadchat.
 *
 * It listens for the ghosts' replies until enough have come or the wait ends, then gives the bot one event with all of them.
 */
/datum/ai_api_consult_request
	/// The brain that asked.
	var/datum/weakref/brain_ref
	/// The question, kept so it can be asked again.
	var/question
	/// Seconds after an unanswered question before it is asked once more, or null for never.
	var/retry_after
	/// Replies so far, as "name: message" lines. Already escaped.
	var/list/replies = list()
	/// Timer that ends the wait.
	var/timeout_timer

/datum/ai_api_consult_request/New(datum/ai_api_brain/silicon/brain, wait_seconds, question, retry_after)
	. = ..()
	brain_ref = WEAKREF(brain)
	src.question = question
	src.retry_after = retry_after
	GLOB.ai_api_consult_requests[brain] = src
	RegisterSignal(SSdcs, COMSIG_AI_API_DEADCHAT_SAID, PROC_REF(on_deadchat_said))
	timeout_timer = addtimer(CALLBACK(src, PROC_REF(finish)), wait_seconds SECONDS, TIMER_STOPPABLE)

/datum/ai_api_consult_request/Destroy()
	UnregisterSignal(SSdcs, COMSIG_AI_API_DEADCHAT_SAID)
	deltimer(timeout_timer)
	var/datum/ai_api_brain/silicon/brain = brain_ref?.resolve()
	if(brain && GLOB.ai_api_consult_requests[brain] == src)
		GLOB.ai_api_consult_requests -= brain
	return ..()

/// Keeps one deadchat message, and finishes the request once there are enough.
/datum/ai_api_consult_request/proc/on_deadchat_said(datum/source, speaker_name, message)
	SIGNAL_HANDLER
	var/datum/ai_api_brain/silicon/brain = brain_ref?.resolve()
	if(!brain)
		qdel(src)
		return
	replies += "[brain.escape_untrusted_text(speaker_name, AI_API_CONSULT_MAX_NAME)]: [brain.escape_untrusted_text(message, AI_API_CONSULT_MAX_REPLY)]"
	if(length(replies) >= AI_API_CONSULT_MAX_REPLIES)
		finish()

/// Gives the bot the replies as one event, then removes the request. With no replies the cooldown is lifted and the question may be asked again later.
/datum/ai_api_consult_request/proc/finish()
	var/datum/ai_api_brain/silicon/brain = brain_ref?.resolve()
	if(brain)
		brain.queue_event(AI_API_EVENT_DEADCHAT, build_event_text())
		if(length(replies))
			ai_api_consult_start_conversation(brain)
		else
			GLOB.ai_api_consult_next_allowed -= brain
			if(retry_after)
				addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_consult_retry), brain_ref, question), retry_after SECONDS)
	qdel(src)

/// Returns the event text: a note that the lines are untrusted, then the lines.
/datum/ai_api_consult_request/proc/build_event_text()
	if(!length(replies))
		return "<deadchat_replies>[AI_API_CONSULT_NO_ANSWER]</deadchat_replies>"
	return "<deadchat_replies note=\"[AI_API_CONSULT_REPLY_NOTE]\">\n[jointext(replies, "\n")]\n</deadchat_replies>"

/// Returns how many ghosts with a player could hear a question.
/proc/ai_api_count_deadchat_listeners()
	var/count = 0
	for(var/mob/dead/observer/ghost in GLOB.dead_mob_list)
		if(ghost.client)
			count++
	return count
