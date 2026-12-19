/// Conversations going on in deadchat, by brain.
GLOBAL_LIST_EMPTY(ai_api_consult_conversations)

/**
 * A conversation between a silicon and the ghosts.
 *
 * It lasts for AI_API_CONSULT_CONVERSATION_WINDOW after the bot last spoke in deadchat. While it lasts, what ghosts say reaches the bot
 * as one batched, low priority event at most every AI_API_CONSULT_BATCH_INTERVAL. Outside a conversation deadchat is not delivered at all.
 */
/datum/ai_api_consult_conversation
	/// The brain talking.
	var/datum/weakref/brain_ref
	/// World time when the conversation ends unless the bot speaks again.
	var/ends_at
	/// Lines waiting for the next batch. Already escaped.
	var/list/pending = list()
	/// Timer of the next batch, or null.
	var/batch_timer

/datum/ai_api_consult_conversation/New(datum/ai_api_brain/silicon/brain)
	. = ..()
	brain_ref = WEAKREF(brain)
	GLOB.ai_api_consult_conversations[brain] = src
	RegisterSignal(SSdcs, COMSIG_AI_API_DEADCHAT_SAID, PROC_REF(on_deadchat_said))
	extend()

/datum/ai_api_consult_conversation/Destroy()
	UnregisterSignal(SSdcs, COMSIG_AI_API_DEADCHAT_SAID)
	deltimer(batch_timer)
	var/datum/ai_api_brain/silicon/brain = brain_ref?.resolve()
	if(brain && GLOB.ai_api_consult_conversations[brain] == src)
		GLOB.ai_api_consult_conversations -= brain
	return ..()

/// Keeps the conversation going for another window.
/datum/ai_api_consult_conversation/proc/extend()
	ends_at = world.time + AI_API_CONSULT_CONVERSATION_WINDOW

/// Keeps a ghost's line for the next batch, while the conversation lasts and no question is collecting replies.
/datum/ai_api_consult_conversation/proc/on_deadchat_said(datum/source, speaker_name, message)
	SIGNAL_HANDLER
	var/datum/ai_api_brain/silicon/brain = brain_ref?.resolve()
	if(!brain || world.time > ends_at)
		qdel(src)
		return
	if(GLOB.ai_api_consult_requests[brain])
		return
	pending += "[brain.escape_untrusted_text(speaker_name, AI_API_CONSULT_MAX_NAME)]: [brain.escape_untrusted_text(message, AI_API_CONSULT_MAX_REPLY)]"
	if(length(pending) > AI_API_CONSULT_MAX_REPLIES)
		pending.Cut(1, 2)
	if(!batch_timer)
		batch_timer = addtimer(CALLBACK(src, PROC_REF(send_batch)), AI_API_CONSULT_BATCH_INTERVAL, TIMER_STOPPABLE)

/// Gives the bot the waiting lines as one low priority event.
/datum/ai_api_consult_conversation/proc/send_batch()
	batch_timer = null
	var/datum/ai_api_brain/silicon/brain = brain_ref?.resolve()
	if(!brain || !length(pending))
		return
	brain.queue_event_with_priority(AI_API_EVENT_DEADCHAT, "<deadchat_replies note=\"[AI_API_CONSULT_REPLY_NOTE]\">\n[jointext(pending, "\n")]\n</deadchat_replies>", AI_API_PRIORITY_LOW)
	pending.Cut()

/// Starts a conversation for the brain, or keeps the one it has going.
/proc/ai_api_consult_start_conversation(datum/ai_api_brain/silicon/brain)
	var/datum/ai_api_consult_conversation/conversation = GLOB.ai_api_consult_conversations[brain]
	if(conversation)
		conversation.extend()
		return
	new /datum/ai_api_consult_conversation(brain)
