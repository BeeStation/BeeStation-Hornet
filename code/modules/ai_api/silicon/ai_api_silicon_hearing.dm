/**
 * Hearing for the Claude-controlled AI.
 *
 * A clientless mob never gets the chat output of Hear(), so the AI mob forwards what it hears to its brain.
 * Everything players say is untrusted: it is escaped and cut before it is placed inside an event tag.
 */

/mob/living/silicon/ai/Hear(atom/movable/speaker, message_language, raw_message, radio_freq, list/spans, list/message_mods = list(), message_range = 0)
	ai_api_brain?.hear_speech(speaker, message_language, raw_message, radio_freq)
	return ..()

/// Called from relay_speech(), which handles holopad speech and speech seen through cameras.
/datum/ai_api_brain/ai/proc/hear_relayed_speech(atom/movable/speaker, datum/language/message_language, raw_message, radio_freq)
	hear_speech(speaker, message_language, raw_message, radio_freq, TRUE)

/**
 * Turns something the AI heard into an event.
 *
 * Only players and other Claude-played silicons are heard: NPC chatter is dropped. The exception is a machine on a station radio channel
 * (see ai_api_silicon_machine_alerts.dm), which is queued marked machine="true" and rate limited. Radio speech is always heard. Other speech is heard when it is relayed through a holopad or camera, or when
 * the speaker is close to the AI core. The AI's own speech is skipped.
 */
/datum/ai_api_brain/ai/proc/hear_speech(atom/movable/speaker, datum/language/message_language, raw_message, radio_freq, relayed = FALSE)
	if(!pawn || !speaker || !can_act())
		return
	var/machine_broadcast = is_machine_broadcast(speaker, radio_freq)
	if(is_own_speech(speaker) || !(machine_broadcast || is_worth_hearing(speaker)))
		return
	if(machine_broadcast)
		queue_machine_radio(speaker, message_language, raw_message, radio_freq)
		return
	if(radio_freq == FREQ_AI_PRIVATE && is_covered_by_stealth_tap(speaker))
		return
	if(!radio_freq && !relayed && get_dist(speaker, pawn) > AI_API_SILICON_NEARBY_RANGE)
		return
	check_watch_words(speaker, message_language, raw_message, radio_freq)
	var/event_text = radio_freq ? build_radio_event(speaker, message_language, raw_message, radio_freq) : build_nearby_event(speaker, message_language, raw_message, relayed)
	if(mentions_me(raw_message))
		add_listener(speaker.get_voice())
	raise_request_need(speaker, raw_message)
	queue_heard_line(radio_freq ? AI_API_EVENT_RADIO : AI_API_EVENT_SPEECH, event_text, raise_for_request(speaker, raw_message, radio_freq ? get_radio_priority(speaker) : AI_API_PRIORITY_NORMAL))

/// Returns TRUE if the speaker is the AI itself, directly or through its radio.
/datum/ai_api_brain/silicon/proc/is_own_speech(atom/movable/speaker)
	if(speaker == pawn)
		return TRUE
	return speaker.GetSource() == pawn

/// Describes a radio message, for example: <radio channel="Security" speaker="Bob" job="Detective">Hello</radio>
/datum/ai_api_brain/silicon/proc/build_radio_event(atom/movable/speaker, datum/language/message_language, raw_message, radio_freq)
	var/channel = escape_untrusted_text(get_radio_name(radio_freq), AI_API_SILICON_MAX_NAME_LENGTH)
	var/job = escape_untrusted_text(speaker.GetJob() || AI_API_SILICON_UNKNOWN_SPEAKER, AI_API_SILICON_MAX_NAME_LENGTH)
	return "<radio channel=\"[channel]\" speaker=\"[get_speaker_name(speaker)]\" job=\"[job]\"[get_language_attributes(speaker, message_language)][get_mention_attribute(raw_message)][get_request_attribute(speaker, raw_message)]>[get_heard_text(speaker, message_language, raw_message)]</radio>"

/// Describes speech near the AI, for example: <speech speaker="Bob" area="Bridge">Hello</speech>
/datum/ai_api_brain/silicon/proc/build_nearby_event(atom/movable/speaker, datum/language/message_language, raw_message, relayed = FALSE)
	var/area/speaker_area = get_area(speaker)
	var/area_name = escape_untrusted_text(speaker_area?.name || AI_API_SILICON_UNKNOWN_SPEAKER, AI_API_SILICON_MAX_NAME_LENGTH)
	return "<speech[relayed ? " via=\"camera\"" : ""] speaker=\"[get_speaker_name(speaker)]\" area=\"[area_name]\"[get_language_attributes(speaker, message_language)][get_mention_attribute(raw_message)][get_request_attribute(speaker, raw_message)]>[get_heard_text(speaker, message_language, raw_message)]</speech>"

/// Returns the escaped voice of the speaker.
/datum/ai_api_brain/silicon/proc/get_speaker_name(atom/movable/speaker)
	return escape_untrusted_text(speaker.get_voice() || AI_API_SILICON_UNKNOWN_SPEAKER, AI_API_SILICON_MAX_NAME_LENGTH)

/// Returns the heard text, translated through the AI's own languages and escaped.
/datum/ai_api_brain/silicon/proc/get_heard_text(atom/movable/speaker, datum/language/message_language, raw_message)
	var/translated = pawn.translate_language(speaker, message_language, raw_message)
	return escape_untrusted_text(translated, AI_API_SILICON_MAX_HEARD_LENGTH)

/// Returns the language attributes of an event tag. The language is always named, and flagged when the AI cannot understand it.
/datum/ai_api_brain/silicon/proc/get_language_attributes(atom/movable/speaker, datum/language/message_language)
	var/datum/language/language_instance = GLOB.language_datum_instances[message_language]
	if(!language_instance)
		return ""
	var/language_name = escape_untrusted_text(language_instance.name, AI_API_SILICON_MAX_NAME_LENGTH)
	var/understood = pawn.has_language(message_language)
	return " language=\"[language_name][understood ? "" : " ([AI_API_SILICON_NOT_UNDERSTOOD])"]\""

/**
 * Makes text from a player safe to place inside an event tag or attribute.
 *
 * The text is decoded (the say system already html-encodes it) and cut first, so an escape sequence is never split, then &, <, > and " are replaced and line breaks
 * become spaces, so the text can neither close its tag nor start a fake line.
 */
/datum/ai_api_brain/silicon/proc/escape_untrusted_text(text, max_length)
	text = copytext(html_decode("[text]"), 1, max_length + 1)
	text = replacetext(text, "&", "&amp;")
	text = replacetext(text, "<", "&lt;")
	text = replacetext(text, ">", "&gt;")
	text = replacetext(text, "\"", "&quot;")
	text = replacetext(text, "\n", " ")
	text = replacetext(text, ascii2text(13), " ")
	return text
