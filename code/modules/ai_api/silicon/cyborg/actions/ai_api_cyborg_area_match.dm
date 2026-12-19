/**
 * The areas of the cyborg's level as the model names them: a name, the open tile in the middle of the area and the
 * distance to it. Names are matched forgivingly: exact, then prefix, then substring, then every word.
 */

/// One area name on the cyborg's level. Areas that share a name are one entry, placed at the instance nearest the cyborg.
/datum/ai_api_cyborg_area_entry
	/// The name, safe to show.
	var/name
	/// Every area of the level with this name.
	var/list/areas = list()
	/// X coordinate of the open tile nearest the middle of the nearest instance.
	var/center_x
	/// Y coordinate of that tile.
	var/center_y
	/// Distance in tiles from the cyborg to that tile.
	var/distance

/// Returns the entry as "Name (x,y)".
/datum/ai_api_cyborg_area_entry/proc/describe()
	return "[name] ([center_x],[center_y])"

/// Returns the open tile at the centre of the entry.
/datum/ai_api_cyborg_area_entry/proc/get_center_turf(z_level)
	return locate(center_x, center_y, z_level)

/// Adds the other entry of the same name: it becomes the placed one if it is nearer.
/datum/ai_api_cyborg_area_entry/proc/merge(datum/ai_api_cyborg_area_entry/other)
	areas += other.areas
	if(other.distance >= distance)
		return
	center_x = other.center_x
	center_y = other.center_y
	distance = other.distance

/// Orders area entries nearest first.
/proc/cmp_ai_api_cyborg_area_distance(datum/ai_api_cyborg_area_entry/a, datum/ai_api_cyborg_area_entry/b)
	return a.distance - b.distance

/// Orders area entries by name length (the name nearest to what was asked for), then nearest first.
/proc/cmp_ai_api_cyborg_area_closeness(datum/ai_api_cyborg_area_entry/a, datum/ai_api_cyborg_area_entry/b)
	var/length_difference = length(a.name) - length(b.name)
	return length_difference || (a.distance - b.distance)

/// Orders area entries by name length, longest first (the most specific name the query contains), then nearest first.
/proc/cmp_ai_api_cyborg_area_longest(datum/ai_api_cyborg_area_entry/a, datum/ai_api_cyborg_area_entry/b)
	var/length_difference = length(b.name) - length(a.name)
	return length_difference || (a.distance - b.distance)

/// Returns the entry for one area on the origin's level, or null if it has no open tile there.
/proc/ai_api_cyborg_measure_area(area/candidate, turf/origin)
	var/list/open_turfs = list()
	var/sum_x = 0
	var/sum_y = 0
	for(var/turf/open/area_turf in candidate.get_turfs_by_zlevel(origin.z)) // Areas keep turfs in lists by level, not in contents.
		if(area_turf.z != origin.z || isspaceturf(area_turf))
			continue
		open_turfs += area_turf
		sum_x += area_turf.x
		sum_y += area_turf.y
	if(!length(open_turfs))
		return null
	var/mean_x = sum_x / length(open_turfs)
	var/mean_y = sum_y / length(open_turfs)
	var/turf/middle
	var/best_squared
	for(var/turf/area_turf as anything in open_turfs)
		var/squared = (area_turf.x - mean_x) ** 2 + (area_turf.y - mean_y) ** 2
		if(isnull(best_squared) || squared < best_squared)
			middle = area_turf
			best_squared = squared
	var/datum/ai_api_cyborg_area_entry/entry = new
	entry.name = ai_api_display_name(candidate.name)
	entry.areas += candidate
	entry.center_x = middle.x
	entry.center_y = middle.y
	entry.distance = get_dist(origin, middle)
	return entry

/// Returns one entry per area name on the cyborg's level, nearest first.
/proc/ai_api_cyborg_area_entries(mob/living/silicon/robot/borg)
	var/turf/origin = get_turf(borg)
	var/list/by_name = list()
	if(!origin)
		return by_name
	for(var/area/candidate as anything in get_sorted_areas())
		var/datum/ai_api_cyborg_area_entry/entry = ai_api_cyborg_measure_area(candidate, origin)
		if(!entry)
			continue
		var/datum/ai_api_cyborg_area_entry/known = by_name[entry.name]
		if(known)
			known.merge(entry)
		else
			by_name[entry.name] = entry
	var/list/entries = list()
	for(var/name in by_name)
		entries += by_name[name]
	return sortTim(entries, GLOBAL_PROC_REF(cmp_ai_api_cyborg_area_distance))

/// Returns the lowercase words of the text, split at anything that is not a letter or digit.
/proc/ai_api_cyborg_split_words(text)
	var/static/regex/separators = regex(@"[^a-z0-9]+", "g")
	var/list/words = splittext(trim(separators.Replace(LOWER_TEXT(text), " ")), " ")
	words -= ""
	return words

/// Returns TRUE if every word of the query (words under the minimum length are ignored) starts a word of the name, or is a plural or longer form of one ("arrivals" for "arrival").
/proc/ai_api_cyborg_words_match(name, query)
	var/list/name_words = ai_api_cyborg_split_words(name)
	var/list/query_words = list()
	for(var/word in ai_api_cyborg_split_words(query))
		if(length(word) >= AI_API_BORG_MIN_WORD_LENGTH)
			query_words += word
	if(!length(query_words))
		return FALSE
	for(var/query_word in query_words)
		var/found = FALSE
		for(var/name_word in name_words)
			if(findtext(name_word, query_word) == 1 || (length(name_word) >= AI_API_BORG_MIN_STEM_LENGTH && findtext(query_word, name_word) == 1))
				found = TRUE
				break
		if(!found)
			return FALSE
	return TRUE

/// Returns TRUE if every word of the name is the start of a word of the query: the query is the name with more said, like "Supermatter Engine Chamber" for "Supermatter Engine".
/proc/ai_api_cyborg_name_in_query(name, query)
	var/list/query_words = ai_api_cyborg_split_words(query)
	var/list/name_words = ai_api_cyborg_split_words(name)
	if(!length(name_words))
		return FALSE
	for(var/name_word in name_words)
		var/found = FALSE
		for(var/query_word in query_words)
			if(findtext(query_word, name_word) == 1)
				found = TRUE
				break
		if(!found)
			return FALSE
	return TRUE

/// Returns how well the name matches the query as an AI_API_BORG_AREA_MATCH_* value, or 0 if it does not match. Ignores case.
/proc/ai_api_cyborg_area_match_tier(name, query)
	var/lowered_name = ai_api_name_key(name)
	var/lowered_query = ai_api_name_key(query)
	if(!length(lowered_query))
		return 0
	if(lowered_name == lowered_query)
		return AI_API_BORG_AREA_MATCH_EXACT
	var/position = findtext(lowered_name, lowered_query)
	if(position == 1)
		return AI_API_BORG_AREA_MATCH_PREFIX
	if(position)
		return AI_API_BORG_AREA_MATCH_SUBSTRING
	if(ai_api_cyborg_words_match(lowered_name, lowered_query))
		return AI_API_BORG_AREA_MATCH_WORDS
	if(ai_api_cyborg_name_in_query(lowered_name, lowered_query))
		return AI_API_BORG_AREA_MATCH_NAME_IN_QUERY
	return 0

/// Returns the text with a trailing "(x,y)" and the space before it removed, as our listings print places.
/proc/ai_api_strip_coordinate_suffix(text)
	var/static/regex/suffix_pattern = regex(@"\s*\(\s*\d{1,5}\s*,\s*\d{1,5}\s*\)\s*$")
	return trim(suffix_pattern.Replace(text, ""))

/// Returns the names that match the area query at the best quality that has any, the closest in name first. Empty if none match.
/proc/ai_api_best_area_name_matches(list/names, query)
	query = ai_api_strip_coordinate_suffix(query)
	var/best_tier = 0
	var/list/matches = list()
	for(var/name as anything in names)
		var/tier = ai_api_cyborg_area_match_tier(name, query)
		if(!tier || (best_tier && tier > best_tier))
			continue
		if(!best_tier || tier < best_tier)
			best_tier = tier
			matches = list()
		matches += name
	return sortTim(matches, best_tier == AI_API_BORG_AREA_MATCH_NAME_IN_QUERY ? GLOBAL_PROC_REF(cmp_ai_api_text_length_desc) : GLOBAL_PROC_REF(cmp_ai_api_text_length_asc))

/// Orders texts longest first.
/proc/cmp_ai_api_text_length_desc(a, b)
	return length(b) - length(a)

/// Orders texts shortest first.
/proc/cmp_ai_api_text_length_asc(a, b)
	return length(a) - length(b)

/// Returns the entries of the best match quality that has any, the closest in name first. Empty if nothing matches.
/proc/ai_api_cyborg_match_areas(list/entries, query)
	query = ai_api_strip_coordinate_suffix(query)
	var/best_tier = 0
	var/list/matches = list()
	for(var/datum/ai_api_cyborg_area_entry/entry as anything in entries)
		var/tier = ai_api_cyborg_area_match_tier(entry.name, query)
		if(!tier || (best_tier && tier > best_tier))
			continue
		if(!best_tier || tier < best_tier)
			best_tier = tier
			matches = list()
		matches += entry
	return sortTim(matches, best_tier == AI_API_BORG_AREA_MATCH_NAME_IN_QUERY ? GLOBAL_PROC_REF(cmp_ai_api_cyborg_area_longest) : GLOBAL_PROC_REF(cmp_ai_api_cyborg_area_closeness))

/// Returns every entry that matches the query in any way, nearest first.
/proc/ai_api_cyborg_filter_areas(list/entries, query)
	var/list/matches = list()
	for(var/datum/ai_api_cyborg_area_entry/entry as anything in entries)
		if(ai_api_cyborg_area_match_tier(entry.name, query))
			matches += entry
	return matches

/// Returns up to limit entries to suggest after a name matched nothing: those sharing a word with it first, then the nearest ones.
/proc/ai_api_cyborg_closest_areas(list/entries, query, limit)
	var/list/query_words = ai_api_cyborg_split_words(query)
	var/list/sharing = list()
	var/list/others = list()
	for(var/datum/ai_api_cyborg_area_entry/entry as anything in entries)
		var/shares = FALSE
		for(var/word in query_words)
			if(length(word) >= AI_API_BORG_MIN_WORD_LENGTH && findtext(LOWER_TEXT(entry.name), word))
				shares = TRUE
				break
		if(shares)
			sharing += entry
		else
			others += entry
	var/list/suggestions = sharing + others
	if(length(suggestions) > limit)
		suggestions.Cut(limit + 1)
	return suggestions

/// Returns the entries as "Name (x,y), Name (x,y)".
/proc/ai_api_cyborg_describe_area_entries(list/entries)
	var/list/described = list()
	for(var/datum/ai_api_cyborg_area_entry/entry as anything in entries)
		described += entry.describe()
	return jointext(described, ", ")

/// Returns TRUE if the name is the query or starts with it: close enough that the query names that area, so it outranks things whose names merely start with the same words.
/proc/ai_api_area_name_is_close(name, query)
	var/tier = ai_api_cyborg_area_match_tier(name, ai_api_strip_coordinate_suffix(query))
	return tier && tier <= AI_API_BORG_AREA_MATCH_PREFIX
