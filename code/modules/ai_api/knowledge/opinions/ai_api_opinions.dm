/**
 * What the AI feels about people.
 *
 * One store holds a score from AI_API_OPINION_MIN to AI_API_OPINION_MAX per person and the last few reasons. People are
 * keyed by their in-game name, never by ckey, so a ckey can neither be shown to the model nor learned from it.
 * Persistence is in ai_api_opinions_storage.dm, the automatic entries in ai_api_opinions_events.dm and the text shown
 * to the model in ai_api_opinions_context.dm.
 */
GLOBAL_DATUM(ai_api_opinions, /datum/ai_api_opinions)
GLOBAL_PROTECT(ai_api_opinions)

/// The one store that uses the real file. Created and loaded on first use.
/proc/ai_api_get_opinions()
	RETURN_TYPE(/datum/ai_api_opinions)
	if(!GLOB.ai_api_opinions)
		GLOB.ai_api_opinions = new /datum/ai_api_opinions(AI_API_OPINIONS_FILE)
		GLOB.ai_api_opinions.load()
	return GLOB.ai_api_opinions

/// Returns text from outside made safe to store and show: one line, no angle brackets or quotes, trimmed and cut to max_length.
/proc/ai_api_opinion_clean_text(text, max_length)
	if(!istext(text))
		return ""
	text = html_decode(text)
	text = replacetext(replacetext(text, "<", ""), ">", "")
	for(var/banned in list("\"", "\n", "\t", ascii2text(13)))
		text = replacetext(text, banned, " ")
	return trim(copytext(trim(text), 1, max_length + 1))

/// Returns the name to remember a mob under: the name it shows, as the AI would see it. Masked people are "Unknown", which is never remembered, so a mask hides who did it.
/proc/ai_api_opinion_name_of(mob/person)
	var/shown = ai_api_opinion_clean_text(person.name, AI_API_OPINION_MAX_NAME_LENGTH)
	return shown == "Unknown" ? null : shown

GENERAL_PROTECT_DATUM(/datum/ai_api_opinions)

/datum/ai_api_opinions
	/// File this store loads and saves. Tests give their own. Null means never saved.
	var/save_path
	/// Person name to score.
	var/list/scores = list()
	/// Person name to list of list(round minute, reason text), oldest first.
	var/list/reasons = list()
	/// "name|reason" to the world time of the last automatic entry, for the cooldown.
	var/list/last_automatic = list()

/datum/ai_api_opinions/New(save_path)
	src.save_path = save_path

/// Returns the stored name that matches name ignoring case, or null if there is none.
/datum/ai_api_opinions/proc/find_name(name)
	var/wanted = LOWER_TEXT(ai_api_opinion_clean_text(name, AI_API_OPINION_MAX_NAME_LENGTH))
	if(!length(wanted))
		return null
	for(var/stored in scores)
		if(LOWER_TEXT(stored) == wanted)
			return stored
	return null

/// Returns the score of a person, or 0 if the AI has no opinion.
/datum/ai_api_opinions/proc/get_score(name)
	var/stored = find_name(name)
	return stored ? scores[stored] : 0

/// Returns the reason lines of a person, oldest first, each list(round minute, text).
/datum/ai_api_opinions/proc/get_reasons(name)
	var/stored = find_name(name)
	return stored ? reasons[stored] : list()

/// Changes a score by delta and notes the reason. Returns the new score, or null if the name is empty.
/datum/ai_api_opinions/proc/adjust(name, delta, reason)
	return set_score(name, get_score(name) + delta, reason)

/// Sets a score, clamped, and notes the reason. Returns the new score, or null if the name is empty or the score not a number.
/datum/ai_api_opinions/proc/set_score(name, new_score, reason)
	if(IsAdminAdvancedProcCall())
		return null
	var/clean_name = ai_api_opinion_clean_text(name, AI_API_OPINION_MAX_NAME_LENGTH)
	if(!length(clean_name) || !isnum(new_score) || isnan(new_score))
		return null
	var/stored = find_name(clean_name)
	if(!stored)
		stored = clean_name
		make_room()
		reasons[stored] = list()
	scores[stored] = clamp(round(new_score), AI_API_OPINION_MIN, AI_API_OPINION_MAX)
	add_reason(stored, reason)
	save()
	return scores[stored]

/// Notes a reason for a person. Only the newest AI_API_OPINION_MAX_REASONS are kept.
/datum/ai_api_opinions/proc/add_reason(stored_name, reason)
	var/clean_reason = ai_api_opinion_clean_text(reason, AI_API_OPINION_MAX_REASON_LENGTH)
	if(!length(clean_reason))
		return
	var/list/person_reasons = reasons[stored_name]
	person_reasons += list(list(get_round_minute(), clean_reason))
	while(length(person_reasons) > AI_API_OPINION_MAX_REASONS)
		person_reasons.Cut(1, 2)

/// Returns the minutes since the round started.
/datum/ai_api_opinions/proc/get_round_minute()
	return max(0, round((world.time - SSticker.round_start_time) / (1 MINUTES)))

/// Forgets the person with the weakest feeling if the store is full, to make room for one more.
/datum/ai_api_opinions/proc/make_room()
	if(length(scores) < AI_API_OPINION_MAX_PEOPLE)
		return
	var/weakest
	for(var/stored in scores)
		if(isnull(weakest) || abs(scores[stored]) < abs(scores[weakest]))
			weakest = stored
	scores -= weakest
	reasons -= weakest

/// Returns every remembered name, strongest liked first and strongest disliked last.
/datum/ai_api_opinions/proc/get_ranked_names()
	RETURN_TYPE(/list)
	if(!length(scores))
		return list()
	return ai_api_opinion_sort_names(scores)

/// Returns the names in values (name to number) ordered from the highest number to the lowest. Insertion sort: at most AI_API_OPINION_MAX_PEOPLE entries.
/proc/ai_api_opinion_sort_names(list/values)
	var/list/sorted = list()
	for(var/name in values)
		var/position = length(sorted) + 1
		while(position > 1 && values[sorted[position - 1]] < values[name])
			position--
		sorted.Insert(position, name)
	return sorted
