// A short gather window before a turn starts, so a burst of events (two radio lines a second apart) costs one request.

/datum/ai_api_brain
	/// REALTIMEOFDAY when the queue went from empty to holding events.
	var/gather_started = 0

/// Returns TRUE if an event is of a kind the model must hear at once.
/datum/ai_api_event/proc/is_urgent()
	if(kind == AI_API_EVENT_DAMAGE || kind == AI_API_EVENT_LAW_CHANGE || kind == AI_API_EVENT_REFLEX)
		return TRUE
	return findtext(text, AI_API_MENTION_ATTRIBUTE) ? TRUE : FALSE

/// Returns TRUE if the queued events may go out now: one is urgent, or the gather window since the first has passed.
/datum/ai_api_brain/proc/is_gather_done()
	if(REALTIMEOFDAY - gather_started >= AI_API_EVENT_GATHER_WINDOW)
		return TRUE
	for(var/datum/ai_api_event/event as anything in events)
		if(event.is_urgent())
			return TRUE
	return FALSE
