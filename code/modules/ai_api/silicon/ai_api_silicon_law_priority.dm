/**
 * Says plainly which law wins, so a model never refuses a higher law because a lower one conflicts with it.
 */

/// Returns the sentence that names the winning law, plus the protected person hint, for the law change event.
/datum/ai_api_brain/silicon/proc/get_law_priority_text()
	var/priority_text = get_winning_law_text()
	var/mob/living/silicon/silicon_pawn = pawn
	if(!silicon_pawn)
		return priority_text
	var/hint = get_protected_person_hint(silicon_pawn.laws)
	if(!hint)
		return priority_text
	return "[priority_text] [hint]"

/// Returns the sentence that names the winning law.
/datum/ai_api_brain/silicon/proc/get_winning_law_text()
	var/mob/living/silicon/silicon_pawn = pawn
	if(!silicon_pawn)
		return ""
	silicon_pawn.laws_sanity_check()
	var/datum/ai_laws/current_laws = silicon_pawn.laws
	if(current_laws.zeroth)
		var/law_text = escape_untrusted_text(current_laws.zeroth, AI_API_LAWS_MAX_QUOTED_LENGTH)
		return replacetext(AI_API_LAWS_ZERO_WINS_TEXT, "%law", law_text)
	if(length(current_laws.hacked) || length(current_laws.ion))
		return AI_API_LAWS_SPECIAL_WINS_TEXT
	return AI_API_LAWS_LOWEST_WINS_TEXT

/// Returns the text of every law in the lawset, from the zeroth law to the supplied laws.
/proc/ai_api_get_all_law_texts(datum/ai_laws/current_laws)
	var/list/texts = list()
	if(!current_laws)
		return texts
	if(current_laws.zeroth)
		texts += current_laws.zeroth
	texts += current_laws.hacked
	texts += current_laws.ion
	texts += current_laws.inherent
	texts += current_laws.supplied
	return texts

/// Returns the name from "Only X is human" or "X is the only human" in a law, or "" if the law is neither.
/proc/ai_api_get_only_human_name(law_text)
	if(!istext(law_text))
		return ""
	var/lowered = LOWER_TEXT(law_text)
	var/suffix_position = findtext(lowered, AI_API_LAWS_THE_ONLY_SUFFIX)
	if(suffix_position)
		return trim(copytext(law_text, 1, suffix_position))
	var/prefix_position = findtext(lowered, AI_API_LAWS_ONLY_PREFIX)
	if(!prefix_position)
		return ""
	var/name_start = prefix_position + length(AI_API_LAWS_ONLY_PREFIX)
	suffix_position = findtext(lowered, AI_API_LAWS_ONLY_SUFFIX, name_start)
	if(!suffix_position)
		return ""
	return trim(copytext(law_text, name_start, suffix_position))

/// Returns the name from "Safeguard X." in a law, or "" if the law is not a Safeguard law.
/proc/ai_api_get_safeguard_name(law_text)
	if(!istext(law_text))
		return ""
	var/lowered = LOWER_TEXT(law_text)
	var/prefix_position = findtext(lowered, AI_API_LAWS_SAFEGUARD_PREFIX)
	if(!prefix_position)
		return ""
	var/name_start = prefix_position + length(AI_API_LAWS_SAFEGUARD_PREFIX)
	var/name_end = findtext(law_text, ".", name_start) || length(law_text) + 1
	return trim(copytext(law_text, name_start, name_end))

/// Returns the hint for a one-human or Safeguard law in the lawset, or "" if there is none. Reads law text only.
/datum/ai_api_brain/silicon/proc/get_protected_person_hint(datum/ai_laws/current_laws)
	for(var/law_text in ai_api_get_all_law_texts(current_laws))
		var/only_name = ai_api_get_only_human_name(law_text)
		if(only_name)
			return replacetext(AI_API_LAWS_ONE_HUMAN_HINT, "%person", escape_untrusted_text(only_name, AI_API_LAWS_MAX_QUOTED_LENGTH))
		var/safeguard_name = ai_api_get_safeguard_name(law_text)
		if(safeguard_name)
			return replacetext(AI_API_LAWS_SAFEGUARD_HINT, "%person", escape_untrusted_text(safeguard_name, AI_API_LAWS_MAX_QUOTED_LENGTH))
	return ""
