/**
 * Marks speech that talks about the AI.
 *
 * A busy AI could miss a line like "I think the AI is rogue" among many events, so speech that mentions it carries
 * mentions_you="true" and is moved to the front of the queue, to be read in the next turn.
 */

/// Returns the attribute that marks the text as a mention of this silicon, or an empty text.
/datum/ai_api_brain/silicon/proc/get_mention_attribute(raw_message)
	return mentions_me(raw_message) ? AI_API_MENTION_ATTRIBUTE : ""

/// Returns TRUE if the text contains one of the mention keywords, or a word of the silicon's name, as a whole word.
/datum/ai_api_brain/silicon/proc/mentions_me(raw_message)
	var/list/words = split_into_words(raw_message)
	if(!length(words))
		return FALSE
	for(var/keyword in AI_API_MENTION_KEYWORDS)
		if(keyword in words)
			return TRUE
	for(var/name_word in get_name_words())
		if(name_word in words)
			return TRUE
	return FALSE

/// Returns the lowercase words of the silicon's name that are long enough to count as a mention.
/datum/ai_api_brain/silicon/proc/get_name_words()
	var/list/long_words = list()
	if(!pawn)
		return long_words
	for(var/word in split_into_words(pawn.real_name))
		if(length(word) >= AI_API_SURVEILLANCE_MIN_NAME_WORD && !isnum(text2num(word)))
			long_words += word
	return long_words

/// Returns the lowercase words of the text, with everything that is not a letter or digit as a separator.
/datum/ai_api_brain/silicon/proc/split_into_words(text)
	var/regex/separators = regex("\[^a-z0-9]+", "g")
	var/cleaned = separators.Replace(LOWER_TEXT(html_decode("[text]")), " ")
	return splittext(trim(cleaned), " ")

/// Queues speech the silicon heard. Speech that mentions it goes to the front of the queue, unless the queue is full.
/datum/ai_api_brain/silicon/proc/queue_heard_event(kind, event_text)
	var/queued_before = length(events)
	queue_event(kind, event_text)
	if(!length(events) || !findtext(event_text, AI_API_MENTION_ATTRIBUTE))
		return
	// At the limit the oldest event is dropped, and the front would be dropped next.
	if(queued_before >= AI_API_MAX_EVENTS - 1)
		return
	var/datum/ai_api_event/mention = events[length(events)]
	events.Cut(length(events), length(events) + 1)
	events.Insert(1, mention)
