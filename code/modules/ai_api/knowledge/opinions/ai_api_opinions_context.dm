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
			present[LOWER_TEXT(shown)] = TRUE
	return present

/// Returns "Name +6 (reason), ..." text for a person.
/datum/ai_api_opinions/proc/describe_person(name)
	var/score = scores[name]
	var/list/person_reasons = reasons[name]
	var/last_reason = length(person_reasons) ? person_reasons[length(person_reasons)][2] : ""
	return "[name] [score > 0 ? "+" : ""][score][length(last_reason) ? " ([last_reason])" : ""]"

/// Returns a short "Name +6" text for a person, without the reason.
/datum/ai_api_opinions/proc/describe_score(name)
	var/score = scores[name]
	return "[name] [score > 0 ? "+" : ""][score]"

/**
 * Returns the context line: the top AI_API_OPINION_LINE_PER_SIDE liked and disliked people among those present, each with
 * a feeling of at least AI_API_OPINION_STRONG. present is an assoc list of lowercase names. Returns "" if nobody fits.
 */
/datum/ai_api_opinions/proc/get_context_text(list/present, prefix = AI_API_OPINION_LINE_AI)
	var/list/ranked = get_ranked_names()
	var/list/liked = list()
	var/list/disliked = list()
	for(var/name in ranked)
		if(present[LOWER_TEXT(name)] && scores[name] >= AI_API_OPINION_STRONG && length(liked) < AI_API_OPINION_LINE_PER_SIDE)
			liked += describe_score(name)
	for(var/i in length(ranked) to 1 step -1)
		var/name = ranked[i]
		if(present[LOWER_TEXT(name)] && scores[name] <= -AI_API_OPINION_STRONG && length(disliked) < AI_API_OPINION_LINE_PER_SIDE)
			disliked += describe_score(name)
	var/list/parts = list()
	if(length(liked))
		parts += "liked [english_list(liked)]"
	if(length(disliked))
		parts += "disliked [english_list(disliked)]"
	return length(parts) ? "[prefix] [parts.Join("; ")]." : ""

/// Returns the opinion line for a cyborg: its connected AI's when that AI is played by Claude, else the cyborg's own. "" when there is nothing to say.
/datum/ai_api_brain/cyborg/proc/get_opinion_text()
	var/prefix = has_claude_ai() ? AI_API_OPINION_LINE_CYBORG : AI_API_OPINION_LINE_AI
	return ai_api_opinion_store_of(src).get_context_text(ai_api_opinion_get_present_names(), prefix)

/**
 * Returns the text of the list tool: which is liked, disliked or all, with up to count people per side, strongest first,
 * each with the score and latest reason.
 */
/datum/ai_api_opinions/proc/get_list_text(which = AI_API_OPINION_WHICH_ALL, count = AI_API_OPINION_LIST_PER_SIDE)
	var/list/ranked = get_ranked_names()
	var/list/liked = list()
	var/list/disliked = list()
	for(var/name in ranked)
		if(scores[name] >= AI_API_OPINION_NOTABLE && length(liked) < count)
			liked += describe_person(name)
	for(var/i in length(ranked) to 1 step -1)
		var/name = ranked[i]
		if(scores[name] <= -AI_API_OPINION_NOTABLE && length(disliked) < count)
			disliked += describe_person(name)
	var/list/sections = list()
	if(which != AI_API_OPINION_WHICH_DISLIKED)
		sections += "Liked:\n[length(liked) ? liked.Join("\n") : "nobody"]"
	if(which != AI_API_OPINION_WHICH_LIKED)
		sections += "Disliked:\n[length(disliked) ? disliked.Join("\n") : "nobody"]"
	if(!length(liked) && !length(disliked))
		return "You have no opinions of anyone yet."
	return sections.Join("\n")
