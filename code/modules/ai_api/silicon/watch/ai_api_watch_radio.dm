// radio_phrase: wake on words in the speech and radio lines the brain already hears. Nothing new is listened to.

/// Returns the text lowercased, with everything but letters, digits and apostrophes turned into single spaces, so whole words can be matched.
/proc/ai_api_watch_normalise(text)
	var/static/regex/junk = regex(@"[^a-z0-9' ]", "g")
	var/static/regex/spaces = regex(@" +", "g")
	return trim(spaces.Replace(junk.Replace(lowertext("[text]"), " "), " "))

/// Returns the value of an attribute in an event tag such as speaker="Bob", or null.
/proc/ai_api_watch_attribute(text, attribute)
	var/start = findtext(text, " [attribute]=\"")
	if(!start)
		return null
	start += length(attribute) + 3
	var/end = findtext(text, "\"", start)
	return end ? copytext(text, start, end) : null

/// Tells the watches of the brain about a line it heard. event_text is the event the brain queued.
/datum/ai_api_watch_set/proc/heard(event_text)
	for(var/datum/ai_api_watch/watch as anything in watches.Copy())
		watch.on_heard(event_text)

/// Called with each speech or radio event the brain queued. A kind that listens overrides it.
/datum/ai_api_watch/proc/on_heard(event_text)
	return

/datum/ai_api_brain/silicon/queue_event(kind, text)
	. = ..()
	if(watch_set && (kind == AI_API_EVENT_RADIO || kind == AI_API_EVENT_SPEECH))
		watch_set.heard(text)

/// Fires when a keyword or phrase is said in a line the brain hears.
/datum/ai_api_watch/radio_phrase
	kind_name = "radio_phrase"
	help = "target = up to 5 words or phrases, comma separated; channel = a radio channel name (optional, default any). An event when one is said as whole words."
	repeating = TRUE
	/// The phrases, normalised.
	var/list/phrases = list()
	/// The channel the line must come on, as it appears in events, or null for any.
	var/channel

/datum/ai_api_watch/radio_phrase/setup(datum/ai_api_tool/watch/tool, list/input)
	var/query = tool.get_text_arg(input, "target", AI_API_WATCH_MAX_TARGET_LENGTH)
	if(!query)
		return tool.describe_text_arg_problem(input, "target", AI_API_WATCH_MAX_TARGET_LENGTH)
	for(var/piece in splittext(query, ","))
		var/phrase = ai_api_watch_normalise(piece)
		if(length(phrase))
			phrases |= phrase
	if(!length(phrases) || length(phrases) > AI_API_WATCH_MAX_PHRASES)
		return "Give 1 to [AI_API_WATCH_MAX_PHRASES] words or phrases in target, separated by commas."
	var/channel_text = tool.get_text_arg(input, "channel", AI_API_WATCH_MAX_TARGET_LENGTH)
	if(channel_text)
		channel = lowertext(get_brain().escape_untrusted_text(channel_text, AI_API_SILICON_MAX_NAME_LENGTH))
	label = "[english_list(phrases)][channel ? " on [channel]" : ""]"
	return null

/datum/ai_api_watch/radio_phrase/on_heard(event_text)
	if(channel && lowertext(ai_api_watch_attribute(event_text, "channel")) != channel)
		return
	var/content_start = findtext(event_text, ">")
	var/content = copytext(event_text, content_start + 1, findtext(event_text, "<", content_start))
	var/padded = " [ai_api_watch_normalise(html_decode(content))] "
	for(var/phrase in phrases)
		if(findtext(padded, " [phrase] "))
			var/speaker = ai_api_watch_attribute(event_text, "speaker")
			fire("heard \"[phrase]\"[speaker ? " from [speaker]" : ""][channel ? " on [channel]" : ""]: [copytext(content, 1, AI_API_WATCH_MAX_HEARD_LENGTH + 1)]")
			return
