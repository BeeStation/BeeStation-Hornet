// What the model is shown of its opinions: a line in the context block and the prompt snippet.

/// Returns the personality part of the system prompt.
/proc/ai_api_get_opinion_prompt()
	return AI_API_OPINION_PROMPT

/// Returns one short line about the people on the station the AI feels strongly about, or "" if there are none.
/datum/ai_api_brain/ai/proc/get_opinion_text()
	return ai_api_get_opinions().get_context_text(ai_api_opinion_get_present_names())

/// Returns the lowercase names of the living people on a station level.
/proc/ai_api_opinion_get_present_names()
	var/list/present = list()
	for(var/mob/living/carbon/human/person in GLOB.human_list)
		var/turf/person_turf = get_turf(person)
		if(person.stat == DEAD || !person_turf || !is_station_level(person_turf.z))
			continue
		var/shown = ai_api_opinion_name_of(person)
		if(shown)
			present[lowertext(shown)] = TRUE
	return present

/// Returns "Name +6 (reason), ..." text for a person.
/datum/ai_api_opinions/proc/describe_person(name)
	var/score = scores[name]
	var/list/person_reasons = reasons[name]
	var/last_reason = length(person_reasons) ? person_reasons[length(person_reasons)][2] : ""
	return "[name] [score > 0 ? "+" : ""][score][length(last_reason) ? " ([last_reason])" : ""]"

/**
 * Returns the context line: people in the present list with a feeling of at least 3 either way, up to
 * AI_API_OPINION_CONTEXT_PEOPLE, strongest first. present is an assoc list of lowercase names. Returns "" if nobody fits.
 */
/datum/ai_api_opinions/proc/get_context_text(list/present)
	var/list/strong = list()
	for(var/name in scores)
		if(present[lowertext(name)] && abs(scores[name]) >= AI_API_OPINION_STRONG)
			strong[name] = abs(scores[name])
	if(!length(strong))
		return ""
	var/list/lines = list()
	for(var/name in ai_api_opinion_sort_names(strong))
		lines += describe_person(name)
		if(length(lines) >= AI_API_OPINION_CONTEXT_PEOPLE)
			break
	return "People you feel strongly about: [english_list(lines)]."

/// Returns the text of the list action: the strongest likes, then the strongest dislikes.
/datum/ai_api_opinions/proc/get_list_text()
	var/list/ranked = get_ranked_names()
	var/list/liked = list()
	var/list/disliked = list()
	for(var/name in ranked)
		if(scores[name] >= AI_API_OPINION_NOTABLE && length(liked) < AI_API_OPINION_LIST_PER_SIDE)
			liked += describe_person(name)
	for(var/i in length(ranked) to 1 step -1)
		var/name = ranked[i]
		if(scores[name] <= -AI_API_OPINION_NOTABLE && length(disliked) < AI_API_OPINION_LIST_PER_SIDE)
			disliked += describe_person(name)
	if(!length(liked) && !length(disliked))
		return "You have no opinions of anyone yet."
	return "Liked:\n[length(liked) ? liked.Join("\n") : "nobody"]\nDisliked:\n[length(disliked) ? disliked.Join("\n") : "nobody"]"
