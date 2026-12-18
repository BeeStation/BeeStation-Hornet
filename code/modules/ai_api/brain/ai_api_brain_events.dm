/// Something that happened in the game that the model should hear about.
/datum/ai_api_event
	/// One of the AI_API_EVENT_* kinds.
	var/kind
	/// What happened, already built by whoever queued it.
	var/text
	/// Station time when it happened.
	var/station_time

/datum/ai_api_event/New(kind, text)
	. = ..()
	src.kind = kind
	src.text = text
	station_time = station_time_timestamp()

/// Returns the event as the text block the model reads.
/datum/ai_api_event/proc/to_text()
	return "\[[station_time]] <event kind=\"[kind]\">[text]</event>"

/// Adds an event to the queue. When the queue is full the oldest event is dropped and counted.
/datum/ai_api_brain/proc/queue_event(kind, text)
	if(!istext(text) || !length(text))
		return
	// Whoever builds the text escapes speech, but a closing tag must never be able to end the event early.
	text = replacetext(ai_api_strip_control_chars(text), "</event", "&lt;/event")
	if(!length(events))
		gather_started = REALTIMEOFDAY
	events += new /datum/ai_api_event(kind, text)
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_EVENT, "[kind]: [text]")
	if(length(events) > AI_API_MAX_EVENTS)
		events.Cut(1, 2)
		dropped_events++

/// Removes up to count events from the front of the queue and returns them.
/datum/ai_api_brain/proc/take_events(count)
	var/list/taken = events.Copy(1, min(count, length(events)) + 1)
	events.Cut(1, length(taken) + 1)
	return taken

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
