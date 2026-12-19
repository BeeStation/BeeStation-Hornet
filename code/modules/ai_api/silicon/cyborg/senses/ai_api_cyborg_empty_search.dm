/**
 * A cyborg's memory of searches that found nothing, so it can be told to ask its AI.
 *
 * Each entry is a list of the query (cleaned and cut) and the time. The first empty search gets a plain hint; from the
 * third similar one in the window the hint is firm.
 */
/datum/ai_api_brain/cyborg
	/// Recent empty searches, each list(query_key, world.time), oldest first.
	var/list/empty_searches = list()

/// Remembers an empty search for the query and returns the hint to end the answer with: plain, or firm after repeats.
/datum/ai_api_brain/cyborg/proc/note_empty_search(query)
	forget_old_empty_searches()
	var/key = copytext(ai_api_name_key(query), 1, AI_API_SEARCH_EMPTY_KEY_LENGTH + 1)
	var/similar = 1
	for(var/list/entry as anything in empty_searches)
		if(is_similar_query(entry[1], key))
			similar++
	empty_searches += list(list(key, world.time))
	if(length(empty_searches) > AI_API_SEARCH_EMPTY_MEMORY_MAX)
		empty_searches.Cut(1, 2)
	return similar >= AI_API_SEARCH_FIRM_AFTER ? AI_API_SEARCH_ASK_AI_FIRM_HINT : AI_API_SEARCH_ASK_AI_HINT

/// Drops the empty searches older than the window.
/datum/ai_api_brain/cyborg/proc/forget_old_empty_searches()
	for(var/list/entry as anything in empty_searches.Copy())
		if(world.time - entry[2] > AI_API_SEARCH_EMPTY_WINDOW)
			empty_searches -= list(entry)

/// Returns TRUE if two cleaned queries are the same or one holds the other. Two empty queries are the same.
/datum/ai_api_brain/cyborg/proc/is_similar_query(first, second)
	if(!length(first) || !length(second))
		return first == second
	return findtext(first, second) || findtext(second, first)
