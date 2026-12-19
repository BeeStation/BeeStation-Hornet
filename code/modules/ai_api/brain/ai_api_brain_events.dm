/// Something that happened in the game that the model should hear about.
/datum/ai_api_event
	/// One of the AI_API_EVENT_* kinds.
	var/kind
	/// What happened, already built by whoever queued it.
	var/text
	/// Station time when it happened.
	var/station_time
	/// One of the AI_API_PRIORITY_* values: how soon the model must hear it.
	var/priority = AI_API_PRIORITY_NORMAL
	/// REALTIMEOFDAY when the event was queued.
	var/queued_at = 0
	/// TRUE for an event that is only information: it never starts a request, and goes out with the next one that is sent anyway.
	var/info_only = FALSE
	/// The least time the event waits, whatever its priority. The planner uses it to put wakes that are close together in one wave.
	var/min_wait = 0

/datum/ai_api_event/New(kind, text, priority = AI_API_PRIORITY_NORMAL)
	. = ..()
	src.kind = kind
	src.text = text
	src.priority = priority
	queued_at = REALTIMEOFDAY
	station_time = station_time_timestamp()

/// Returns the event as the text block the model reads.
/datum/ai_api_event/proc/to_text()
	return "\[[station_time]] <event kind=\"[kind]\">[text]</event>"

/// Adds an event to the queue and returns it, or null if there was nothing to queue. When the queue is full the oldest event is dropped and counted.
/// Its priority comes from get_event_priority(). A caller that knows better uses queue_event_with_priority().
/datum/ai_api_brain/proc/queue_event(kind, text)
	if(!istext(text) || !length(text))
		return null
	// Whoever builds the text escapes speech, but a closing tag must never be able to end the event early.
	text = replacetext(ai_api_strip_control_chars(text), "</event", "&lt;/event")
	var/datum/ai_api_event/queued = new(kind, text, get_event_priority(kind, list("text" = text)))
	events += queued
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_EVENT, "[kind]: [text]")
	if(length(events) > AI_API_MAX_EVENTS)
		events.Cut(1, 2)
		dropped_events++
	return queued

/// Adds an event with a priority chosen by the caller, overriding get_event_priority(). Returns the event, or null if it was not queued.
/datum/ai_api_brain/proc/queue_event_with_priority(kind, text, priority)
	var/datum/ai_api_event/queued = queue_event(kind, text)
	if(queued)
		queued.priority = priority
	return queued

/// Removes up to count events from the front of the queue and returns them.
/datum/ai_api_brain/proc/take_events(count)
	var/list/taken = events.Copy(1, min(count, length(events)) + 1)
	events.Cut(1, length(taken) + 1)
	return taken

/// Drops information events that nobody read in AI_API_TIERS_INFO_LIFETIME, so old news never reaches a model.
/datum/ai_api_brain/proc/prune_info_events()
	for(var/datum/ai_api_event/event as anything in events.Copy())
		if(event.info_only && REALTIMEOFDAY - event.queued_at > AI_API_TIERS_INFO_LIFETIME)
			events -= event

/// Takes up to SSai_api.max_batch events and returns them as text blocks, led by a note about dropped events.
/datum/ai_api_brain/proc/build_event_blocks()
	var/list/blocks = list()
	if(dropped_events)
		blocks += list(make_text_block("[dropped_events] older events were dropped."))
		dropped_events = 0
	for(var/datum/ai_api_event/event as anything in take_events(SSai_api.max_batch))
		blocks += list(make_text_block(event.to_text()))
	return blocks

/// Returns the user message that starts a turn: the queued events, then the laws and state.
/datum/ai_api_brain/proc/build_event_message()
	return list("role" = "user", "content" = build_chain_blocks())

/// Returns a text content block.
/datum/ai_api_brain/proc/make_text_block(text)
	// The API rejects a request with an empty text block.
	text = ai_api_strip_control_chars(text)
	return list("type" = "text", "text" = length(text) ? text : AI_API_EMPTY_TEXT)
