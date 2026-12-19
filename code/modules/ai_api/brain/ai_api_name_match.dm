/**
 * The one way the tools write and match names.
 *
 * Game names carry \improper and \proper markers ("\improper Patients' Rooms APC") that no player or model ever types, so
 * every name is cleaned with ai_api_display_name() before it is shown or compared, on both sides of a match.
 */

/// Returns the name as a player reads it: no \improper or \proper markers, html entities decoded, no tags, capped.
/proc/ai_api_display_name(name)
	if(!istext(name))
		return ""
	var/text = replacetext(replacetext(format_text(name), "\improper", ""), "\proper", "")
	return trim(strip_html_simple(html_decode(text), AI_API_NAME_MAX_LENGTH))

/// Returns the lowercase display name with runs of white space made one space: what two names are compared by.
/proc/ai_api_name_key(name)
	var/static/regex/white_space = regex(@"\s+", "g")
	return trim(white_space.Replace(LOWER_TEXT(ai_api_display_name(name)), " "))

/// Returns TRUE if the word looks like the random id that ends machine names: exactly AI_API_SHORT_ID_LENGTH letters and digits, with a digit or a capital after the first character.
/proc/ai_api_is_short_id(word)
	var/static/regex/alphanumeric = regex(@"^[A-Za-z0-9]+$")
	var/static/regex/digit_or_inner_capital = regex(@"[0-9]|^.+[A-Z]")
	if(!istext(word) || length(word) != AI_API_SHORT_ID_LENGTH)
		return FALSE
	return !!alphanumeric.Find(word) && !!digit_or_inner_capital.Find(word)

/// Returns the names that end in the short id the query ends with ("h4Pns", or "Medbay firelock h4Pns"), or an empty list.
/proc/ai_api_match_short_id(list/names, query)
	var/list/found = list()
	var/list/words = splittext(trim("[query]"), " ")
	var/id = length(words) ? words[length(words)] : null
	if(!ai_api_is_short_id(id))
		return found
	var/ending = " [LOWER_TEXT(id)]"
	for(var/name as anything in names)
		if(copytext(ai_api_name_key(name), -length(ending)) == ending)
			found += name
	return found

/**
 * Returns the entries of names that the query names, as the entries themselves: the exact name alone if there is one,
 * else every name starting with the query, else the names ending in the short id the query ends with.
 * Case, markers, entities and spacing are ignored on both sides.
 */
/proc/ai_api_match_names(list/names, query)
	var/list/prefixed = list()
	var/query_key = ai_api_name_key(query)
	if(!length(query_key))
		return prefixed
	for(var/name as anything in names)
		var/name_key = ai_api_name_key(name)
		if(name_key == query_key)
			return list(name)
		if(findtext(name_key, query_key) == 1)
			prefixed += name
	if(length(prefixed))
		return prefixed
	return ai_api_match_short_id(names, query)

/// Returns an assoc list of area display name to the list of areas with that name.
/proc/ai_api_areas_by_name()
	var/list/by_name = list()
	for(var/area/candidate as anything in get_sorted_areas())
		var/area_name = ai_api_display_name(candidate.name)
		if(!length(area_name))
			continue
		if(!by_name[area_name])
			by_name[area_name] = list()
		by_name[area_name] += candidate
	return by_name

/// Returns the areas of the one name the query best matches (exact, prefix, substring or words), or an empty list if it matches no name or several.
/proc/ai_api_find_areas(query)
	var/list/by_name = ai_api_areas_by_name()
	var/list/names = ai_api_best_area_name_matches(assoc_to_keys(by_name), query)
	if(length(names) != 1)
		return list()
	return by_name[names[1]]

/// Returns the area names the query names closely (exactly, or as the start of the name), for an error asking which one is meant. Empty if no name is that close.
/proc/ai_api_close_area_names(query)
	var/list/names = ai_api_best_area_name_matches(assoc_to_keys(ai_api_areas_by_name()), query)
	if(length(names) && !ai_api_area_name_is_close(names[1], query))
		return list()
	return names
