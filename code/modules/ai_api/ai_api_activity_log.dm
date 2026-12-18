GENERAL_PROTECT_DATUM(/datum/ai_api_activity_entry)

/// A single line of the AI activity log.
/datum/ai_api_activity_entry
	/// Station time when the entry was made.
	var/station_time
	/// world.time when the entry was made.
	var/world_time
	/// Which brain or actor did it, for example the AI's or a cyborg's name.
	var/source
	/// One of the AI_API_ACTIVITY_* kinds.
	var/kind
	/// What happened. Stored raw, so it must be html-encoded before it is displayed.
	var/text

/datum/ai_api_activity_entry/New(source, kind, text)
	. = ..()
	station_time = station_time_timestamp()
	world_time = world.time
	src.source = source
	src.kind = kind
	src.text = text

/// Bounded log of what the AI has done. When it is full the oldest entry is dropped.
GENERAL_PROTECT_DATUM(/datum/ai_api_activity_log)

/datum/ai_api_activity_log
	/// Entries, oldest first.
	var/list/datum/ai_api_activity_entry/entries = list()

/// Adds an entry, dropping the oldest when the log is full. The text is cut to AI_API_ACTIVITY_MAX_TEXT.
/datum/ai_api_activity_log/proc/add(source, kind, text)
	entries += new /datum/ai_api_activity_entry(source, kind, copytext("[text]", 1, AI_API_ACTIVITY_MAX_TEXT + 1))
	if(length(entries) > AI_API_ACTIVITY_LOG_CAP)
		entries.Cut(1, 2)

/// Returns up to count entries, newest first. kind_filter is an AI_API_ACTIVITY_* kind, or null for every kind.
/datum/ai_api_activity_log/proc/get_recent(count, kind_filter)
	var/list/result = list()
	for(var/i in length(entries) to 1 step -1)
		if(length(result) >= count)
			break
		var/datum/ai_api_activity_entry/entry = entries[i]
		if(kind_filter && entry.kind != kind_filter)
			continue
		result += entry
	return result

/**
 * Records something the AI (or its controls) did, and writes it to the game log.
 *
 * Stage 2 must call this for every tool call (the tool name plus a compact JSON of its input, truncated),
 * every say (radio, holopad, announcement), model text written without a tool call, heard events (as
 * AI_API_ACTIVITY_EVENT), law changes, history compactions and memory writes.
 *
 * source is the brain's name, kind is an AI_API_ACTIVITY_* define. The text is scrubbed of the API key.
 */
/datum/controller/subsystem/ai_api/proc/log_activity(source, kind, text)
	text = key_holder ? key_holder.scrub("[text]") : "[text]"
	activity_log?.add(source, kind, text)
	log_game("AI API: [source] [kind]: [copytext(text, 1, AI_API_ACTIVITY_MAX_TEXT + 1)]")
