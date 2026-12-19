// Which mind hears which event. The game's hooks all end at the front desk's queue_event(), so the routing is decided here, by kind:
// law changes, antagonist goals, objectives, core damage, watches and overdue or failed jobs go to the planner (after a short wait,
// so wakes that are close together go in one wave), and the front desk keeps a one-line copy that never wakes it. Everything else is
// the front desk's: radio, the rounds digest, cyborg questions and idle cyborgs, supermatter checklist changes and ordinary job pings.

/// Sends an event to the planner when its kind belongs to it. Returns the event the front desk got, if any. Without a planner this is the plain queue.
/datum/ai_api_brain/ai/queue_event(kind, text)
	if(!planner || !is_planner_event(kind, text))
		return ..()
	if(planner.is_available())
		planner.queue_event(kind, text)
		return queue_planner_info(kind, text)
	// The planner is paused: the front desk carries on alone and sees the event as it would have without a planner.
	if(kind in AI_API_TIERS_BUSY_QUEUED_KINDS)
		planner.queue_event(kind, text)
	note_planner_busy()
	return ..()

/// Returns TRUE if the event is the planner's: its kind always is, or its text marks an objective's job ping or a failed job.
/datum/ai_api_brain/ai/proc/is_planner_event(kind, text)
	if(kind in AI_API_TIERS_PLANNER_EVENT_KINDS)
		return TRUE
	if(kind == AI_API_EVENT_JOB_PING)
		return !!findtext(text, AI_API_TIERS_OBJECTIVE_MARK)
	if(kind != AI_API_EVENT_JOB_CLOSED)
		return FALSE
	for(var/failed_mark in AI_API_TIERS_FAILED_MARKS)
		if(findtext(text, failed_mark))
			return TRUE
	return FALSE

/// Gives the front desk a one-line copy of an event the planner got. It never starts a request on its own.
/datum/ai_api_brain/ai/proc/queue_planner_info(kind, text)
	var/line = copytext(text, 1, findtext(text, "\n") || 0)
	line = copytext(line, 1, AI_API_TIERS_INFO_MAX_LENGTH + 1)
	var/datum/ai_api_event/info = queue_event(AI_API_EVENT_PLANNER_INFO, "[kind]: [line] (your planner handles this)")
	if(!info)
		return null
	info.info_only = TRUE
	info.priority = AI_API_PRIORITY_LOW
	trim_info_events()
	return info

/// Keeps at most AI_API_TIERS_INFO_MAX_EVENTS information events waiting, dropping the oldest.
/datum/ai_api_brain/ai/proc/trim_info_events()
	var/list/infos = list()
	for(var/datum/ai_api_event/event as anything in events)
		if(event.info_only)
			infos += event
	while(length(infos) > AI_API_TIERS_INFO_MAX_EVENTS)
		events -= infos[1]
		infos.Cut(1, 2)

/// The planner waits a few seconds for more wakes before it goes, so one request answers a burst. Events the attach queues are not for it.
/datum/ai_api_brain/ai/planner/queue_event(kind, text)
	if(suppress_events)
		return null
	. = ..()
	var/datum/ai_api_event/queued = .
	if(queued)
		queued.min_wait = AI_API_TIERS_COALESCE_WINDOW

/// The planner does not hear the game: radio, speech, announcements and machines reach the front desk only.
/datum/ai_api_brain/ai/planner/hear_speech(atom/movable/speaker, datum/language/message_language, raw_message, radio_freq, relayed = FALSE)
	return

/datum/ai_api_brain/ai/planner/hear_binary(mob/living/speaker, raw_message)
	return

/datum/ai_api_brain/ai/planner/hear_announcement(title, text)
	return

/// The kinds of the planner's events whose priority is not the default.
/datum/ai_api_brain/ai/planner/get_event_priority(kind, list/data)
	if(kind == AI_API_EVENT_MODULE_DECISION)
		return AI_API_PRIORITY_URGENT
	if(kind == AI_API_EVENT_INTERNAL)
		return AI_API_PRIORITY_NORMAL
	return ..()

/// Tells the front desk, once, that the planner is paused, so it keeps the station safe with its own tools.
/datum/ai_api_brain/ai/proc/note_planner_busy()
	if(planner_busy_told)
		return
	planner_busy_told = TRUE
	queue_event(AI_API_EVENT_SYSTEM, "Your planner is busy and cannot be woken for a while. Escalations wait for it. Keep the station safe within your own tools, and do not do what only the planner may.")

/// Tells the front desk that the planner is back, once.
/datum/ai_api_brain/ai/proc/note_planner_back()
	if(!planner_busy_told)
		return
	planner_busy_told = FALSE
	queue_event(AI_API_EVENT_SYSTEM, "Your planner is back.")

/// TRUE after the front desk was told the planner is paused, until it is told the planner is back.
/datum/ai_api_brain/ai/var/planner_busy_told = FALSE
