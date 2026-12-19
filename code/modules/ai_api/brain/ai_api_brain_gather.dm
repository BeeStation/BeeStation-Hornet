// How soon queued events go out. Urgent events start a request at once, normal ones after a short gather window so a burst
// costs one request, and low ones wait for the poll. When a request goes out anyway, every waiting event rides with it.

/// Returns TRUE if an event is of a kind the model must hear at once.
/datum/ai_api_event/proc/is_urgent()
	return priority == AI_API_PRIORITY_URGENT

/// Returns how long the event may wait before it starts a request.
/datum/ai_api_event/proc/get_gather_window()
	switch(priority)
		if(AI_API_PRIORITY_URGENT)
			return 0
		if(AI_API_PRIORITY_LOW)
			return AI_API_LOW_POLL_INTERVAL
	return AI_API_EVENT_GATHER_WINDOW

/// Returns TRUE if the event has waited as long as its priority allows.
/datum/ai_api_event/proc/is_ready()
	if(info_only)
		return FALSE
	return REALTIMEOFDAY - queued_at >= max(get_gather_window(), min_wait)

/**
 * Returns the priority of an event of this kind: one of the AI_API_PRIORITY_* values.
 *
 * data holds what the caller knows: "text" (the event text) and, for a subtype that asks, more. A mention is always urgent.
 * Subtypes and other agents override this to decide for their own kinds, and call ..() for the rest.
 */
/datum/ai_api_brain/proc/get_event_priority(kind, list/data)
	if(kind in AI_API_URGENT_EVENT_KINDS)
		return AI_API_PRIORITY_URGENT
	if(kind in AI_API_LOW_EVENT_KINDS)
		return AI_API_PRIORITY_LOW
	if(findtext(data?["text"], AI_API_MENTION_ATTRIBUTE))
		return AI_API_PRIORITY_URGENT
	return AI_API_PRIORITY_NORMAL

/// Returns TRUE if the queued events, or the tool results held back, may go out now: one has waited as long as its priority allows.
/datum/ai_api_brain/proc/is_gather_done()
	if(length(held_results) && REALTIMEOFDAY - held_since >= AI_API_FIRE_AND_FORGET_MAX_HOLD)
		return TRUE
	for(var/datum/ai_api_event/event as anything in events)
		if(event.is_ready())
			return TRUE
	return FALSE

/// Returns TRUE if the last request was sent long enough ago to start a new one. Everything that is ready then goes in one wave.
/datum/ai_api_brain/proc/is_wave_open()
	return (REALTIMEOFDAY - last_request_time) >= SSai_api.poll_interval
