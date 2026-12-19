/**
 * Request detection.
 *
 * A heard line from a person (never a silicon) is a request when it names the silicon or its role, or is a general call
 * for help. It is only tagged request="true" and raised to normal priority: what it says stays untrusted text for the model to judge.
 */

/// Returns the lowercase words of the text, with everything that is not a letter or digit as a separator.
/proc/ai_api_request_words(text)
	var/static/regex/separators = regex(@"[^a-z0-9]+", "g")
	return splittext(trim(separators.Replace(LOWER_TEXT(html_decode("[text]")), " ")), " ")

/// Returns TRUE if the words contain the phrase as whole words, in order.
/proc/ai_api_words_have_phrase(list/words, phrase)
	return !!findtext(" [words.Join(" ")] ", " [phrase] ")

/// Returns TRUE if the words contain any of the phrases.
/proc/ai_api_words_have_any(list/words, list/phrases)
	for(var/phrase in phrases)
		if(ai_api_words_have_phrase(words, phrase))
			return TRUE
	return FALSE

/// Returns TRUE if the text is a general call for help.
/proc/ai_api_is_help_call(text)
	return ai_api_words_have_any(ai_api_request_words(text), AI_API_REQUEST_HELP_PHRASES)

/// Returns the names of the cyborg models a call for help fits: medical for injuries, engineering for the station, any (an empty list) otherwise.
/proc/ai_api_request_models(text)
	var/list/words = ai_api_request_words(text)
	if(ai_api_words_have_any(words, AI_API_REQUEST_MEDICAL_WORDS))
		return AI_API_NEED_MODELS_MEDICAL
	if(ai_api_words_have_any(words, AI_API_REQUEST_ENGINEERING_WORDS))
		return AI_API_NEED_MODELS_ENGINEERING
	return list()

/// Returns what the game can check about a call for help: a hurt person, an area without power, or nothing.
/proc/ai_api_request_check_kind(text)
	var/list/words = ai_api_request_words(text)
	if(ai_api_words_have_any(words, AI_API_REQUEST_MEDICAL_WORDS))
		return AI_API_REQUEST_CHECK_PERSON
	if(ai_api_words_have_any(words, list("power", "no power", "power out")))
		return AI_API_REQUEST_CHECK_POWER
	return AI_API_REQUEST_CHECK_NONE

/// Returns the mob that really spoke, not the radio's virtual speaker.
/datum/ai_api_brain/silicon/proc/get_real_speaker(atom/movable/speaker)
	return speaker.GetSource() || speaker

/// Returns the words of the silicon's own role, such as "ai" for the AI.
/datum/ai_api_brain/silicon/proc/get_request_role_words()
	return list()

/datum/ai_api_brain/ai/get_request_role_words()
	return AI_API_REQUEST_AI_ROLE_WORDS

/datum/ai_api_brain/cyborg/get_request_role_words()
	return AI_API_REQUEST_CYBORG_ROLE_WORDS

/// Returns TRUE if the words name this silicon, by name or by role.
/datum/ai_api_brain/silicon/proc/words_address_me(list/words)
	return names_me_by_name(words) || ai_api_words_have_any(words, get_request_role_words())

/// Returns TRUE if a whole word of the silicon's name is among the words.
/datum/ai_api_brain/silicon/proc/names_me_by_name(list/words)
	for(var/name_word in get_name_words())
		if(name_word in words)
			return TRUE
	return FALSE

/// Returns TRUE if a person's line is work for this silicon: it addresses it, or it is a general call for help. Silicons never make requests.
/datum/ai_api_brain/silicon/proc/is_request_line(atom/movable/speaker, raw_message)
	if(issilicon(get_real_speaker(speaker)))
		return FALSE
	return words_address_me(ai_api_request_words(raw_message)) || ai_api_is_help_call(raw_message)

/// Returns the attribute that tags the line as a request, or an empty text.
/datum/ai_api_brain/silicon/proc/get_request_attribute(atom/movable/speaker, raw_message)
	return is_request_line(speaker, raw_message) ? AI_API_REQUEST_ATTRIBUTE : ""

/// Returns the priority a heard line is raised to: at least normal for a request, otherwise the priority it had.
/datum/ai_api_brain/silicon/proc/raise_for_request(atom/movable/speaker, raw_message, priority)
	if(!is_request_line(speaker, raw_message))
		return priority
	return min(priority, AI_API_PRIORITY_NORMAL)
