// words: wake on words in the speech and radio lines the brain already hears. Nothing new is listened to.

/// Returns the text lowercased, with everything but letters, digits and apostrophes turned into single spaces, so whole words can be matched.
/proc/ai_api_watch_normalise(text)
	var/static/regex/junk = regex(@"[^a-z0-9' ]", "g")
	var/static/regex/spaces = regex(@" +", "g")
	return trim(spaces.Replace(junk.Replace(LOWER_TEXT("[text]"), " "), " "))

/// Tells the watches of the brain about a line it heard. heard_text is what the brain understood, not yet escaped; place_text says where it was said.
/datum/ai_api_watch_set/proc/heard(atom/movable/speaker, heard_text, place_text)
	for(var/datum/ai_api_watch/watch as anything in watches.Copy())
		watch.on_heard(speaker, heard_text, place_text)

/// Called with each line the brain hears. A kind that listens overrides it.
/datum/ai_api_watch/proc/on_heard(atom/movable/speaker, heard_text, place_text)
	return

/// Passes a line the AI heard to its words watches. Called from hear_speech() once the line is known to be one the AI hears.
/datum/ai_api_brain/ai/proc/check_watch_words(atom/movable/speaker, datum/language/message_language, raw_message, radio_freq)
	if(!length(watch_set?.watches))
		return
	var/place_text = radio_freq ? "radio channel [get_radio_name(radio_freq)]" : "near the AI in [speaker_area_name(speaker)]"
	watch_set.heard(speaker, pawn.translate_language(speaker, message_language, raw_message), place_text)

/// Returns the name of the area the speaker is in, for an event.
/datum/ai_api_brain/ai/proc/speaker_area_name(atom/movable/speaker)
	var/area/speaker_area = get_area(speaker)
	return speaker_area?.name || AI_API_SILICON_UNKNOWN_SPEAKER

/// Fires when anyone the AI hears says one of the words, as whole words. Urgent, and stays on.
/datum/ai_api_watch/words
	kind_name = "words"
	help = "words = up to 5 words or phrases (a list). An urgent event whenever someone you can hear says one as whole words."
	repeating = TRUE
	urgent = TRUE
	cooldown = AI_API_WATCH_WORDS_COOLDOWN
	/// The phrases, normalised.
	var/list/phrases = list()

/datum/ai_api_watch/words/setup(datum/ai_api_tool/watch/tool, list/input)
	var/list/raw_words = input?["words"]
	if(isnull(raw_words)) // The old radio_phrase way: a comma separated target.
		raw_words = input?["target"]
	if(istext(raw_words))
		raw_words = splittext(raw_words, ",")
	if(!islist(raw_words))
		return "words is missing. Give a list of 1 to [AI_API_WATCH_MAX_PHRASES] words or phrases."
	for(var/piece in raw_words)
		if(!istext(piece) || length(piece) > AI_API_WATCH_MAX_WORD_LENGTH)
			return "Each word must be text of at most [AI_API_WATCH_MAX_WORD_LENGTH] characters."
		var/phrase = ai_api_watch_normalise(piece)
		if(length(phrase))
			phrases |= phrase
	if(!length(phrases) || length(phrases) > AI_API_WATCH_MAX_PHRASES)
		return "Give 1 to [AI_API_WATCH_MAX_PHRASES] words or phrases in words."
	label = "\"[phrases.Join("\", \"")]\""
	return null

/datum/ai_api_watch/words/on_heard(atom/movable/speaker, heard_text, place_text)
	var/padded = " [ai_api_watch_normalise(html_decode(heard_text))] "
	for(var/phrase in phrases)
		if(findtext(padded, " [phrase] "))
			report_phrase(phrase, speaker, heard_text, place_text)
			return

/// Fires for a line that holds the phrase, naming the speaker, the place and the escaped line.
/datum/ai_api_watch/words/proc/report_phrase(phrase, atom/movable/speaker, heard_text, place_text)
	var/datum/ai_api_brain/silicon/brain = get_brain()
	var/handle = ai_api_handle_tag(brain.get_handles(), speaker)
	var/who = "[brain.get_speaker_name(speaker)][handle ? " [handle]" : ""]"
	var/place = brain.escape_untrusted_text(place_text, AI_API_WATCH_MAX_NAME_LENGTH)
	var/line = brain.escape_untrusted_text(heard_text, AI_API_WATCH_MAX_HEARD_LENGTH)
	fire("heard \"[phrase]\" from [who] ([place]): \"[line]\".")
