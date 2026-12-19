/**
 * Lookup tables of game types for the out-of-character reference tools.
 *
 * One category is built the first time it is used and then kept for the rest of the round. Building walks
 * subtypesof() once and reads initial() values, so nothing is instantiated. The cost is a single pass over
 * the category: a few thousand types for items, far fewer for the rest. The build never sleeps, so two
 * callers cannot build the same category at once.
 *
 * Types are never made from text. A model-supplied typepath string is only ever used as a key into the
 * lists built here.
 */
GLOBAL_DATUM_INIT(ai_api_game_index, /datum/ai_api_game_index, new)

/datum/ai_api_game_index
	/// Category -> assoc list of "[typepath]" = typepath. A category is missing until it is first used.
	var/list/entries = list()
	/// Category -> assoc list of "[typepath]" = lowercased name, used for searching.
	var/list/lower_names = list()
	/// Reads fields out of types for display.
	var/datum/ai_api_game_describer/describer = new

/datum/ai_api_game_index/Destroy()
	QDEL_NULL(describer)
	return ..()

/// Builds the category if needed and returns its "[typepath]" = typepath list, or null for an unknown category.
/datum/ai_api_game_index/proc/get_entries(category)
	if(!(category in AI_API_GAME_CATEGORIES))
		return null
	if(!entries[category])
		build_category(category)
	return entries[category]

/// Fills the lists for one category. Skips abstract types, unnamed types and admin or debug paths.
/datum/ai_api_game_index/proc/build_category(category)
	var/list/category_entries = list()
	var/list/category_names = list()
	for(var/path in get_source_types(category))
		if(is_excluded(category, path))
			continue
		var/type_name = describer.get_name(category, path)
		if(!length(type_name))
			continue
		category_entries["[path]"] = path
		category_names["[path]"] = LOWER_TEXT(type_name)
	entries[category] = category_entries
	lower_names[category] = category_names

/// Returns TRUE if the type should not be offered to the model: abstract types and admin, debug or centcom paths.
/datum/ai_api_game_index/proc/is_excluded(category, path)
	var/datum/candidate = path
	if(initial(candidate.abstract_type) == path)
		return TRUE
	var/path_text = "[path]"
	for(var/fragment in get_excluded_fragments())
		if(findtext(path_text, fragment))
			return TRUE
	return describer.is_placeholder(category, path)

/// Path fragments that mark admin, debug and centcom-only content.
/datum/ai_api_game_index/proc/get_excluded_fragments()
	var/static/list/fragments = list("/debug", "/admin", "/badmin", "/centcom")
	return fragments

/// Returns the category whose root type is the path text or contains it, or null. Does not build anything.
/datum/ai_api_game_index/proc/get_category_for_text(path_text)
	for(var/category in AI_API_GAME_CATEGORIES)
		var/root_text = "[get_root_type(category)]"
		if(path_text == root_text || findtext(path_text, "[root_text]/", 1, length(root_text) + 2))
			return category
	return null

/// Returns the type path an entry belongs to, or null if the text is not in the index. This is the only way text becomes a type.
/datum/ai_api_game_index/proc/find_entry(path_text)
	if(!istext(path_text) || length(path_text) > AI_API_GAME_MAX_QUERY_LENGTH)
		return null
	var/category = get_category_for_text(path_text)
	if(!category)
		return null
	var/list/category_entries = get_entries(category)
	return category_entries?[path_text]

/// Returns the category of an indexed type path, or null.
/datum/ai_api_game_index/proc/get_category_of(path)
	return get_category_for_text("[path]")

/**
 * Finds entries whose name contains the query, then entries whose path does.
 * Returns a list of list(category, path), at most limit long. An empty category searches all of them.
 */
/datum/ai_api_game_index/proc/search(query, category, limit)
	var/list/found = list()
	var/list/path_matches = list()
	query = LOWER_TEXT(query)
	for(var/searched_category in (category ? list(category) : AI_API_GAME_CATEGORIES))
		var/list/category_entries = get_entries(searched_category)
		var/list/category_names = lower_names[searched_category]
		for(var/path_text in category_entries)
			if(findtext(category_names[path_text], query))
				found += list(list(searched_category, category_entries[path_text]))
			else if(length(path_matches) < limit && findtext(LOWER_TEXT(path_text), query))
				path_matches += list(list(searched_category, category_entries[path_text]))
			if(length(found) >= limit)
				return found
	for(var/list/match as anything in path_matches)
		if(length(found) >= limit)
			break
		found += list(match)
	return found
