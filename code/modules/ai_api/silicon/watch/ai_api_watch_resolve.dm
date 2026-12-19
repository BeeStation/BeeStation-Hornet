// Finds what a watch is about from the model's text. The text is untrusted: it is only ever compared with names the game
// holds, never turned into a type or a reference.

/// Returns the indexes of the names that equal the query, ignoring case and \improper markers, or if none do, the ones that start with it.
/proc/ai_api_watch_match(list/names, query)
	var/lowered = ai_api_name_key(query)
	var/list/exact = list()
	var/list/prefixed = list()
	for(var/i in 1 to length(names))
		var/lowered_name = ai_api_name_key(names[i])
		if(lowered_name == lowered)
			exact += i
		else if(findtext(lowered_name, lowered) == 1)
			prefixed += i
	return length(exact) ? exact : prefixed

/// Returns the names at the indexes as text for an error, capped.
/datum/ai_api_watch/proc/list_names(list/names, list/indexes)
	var/datum/ai_api_brain/silicon/brain = get_brain()
	var/list/shown = list()
	for(var/index in indexes)
		if(length(shown) >= AI_API_WATCH_MAX_LISTED)
			break
		shown += brain.escape_untrusted_text(names[index], AI_API_WATCH_MAX_NAME_LENGTH)
	var/more = length(indexes) - length(shown)
	return "[english_list(shown)][more > 0 ? " and [more] more" : ""]"

/// Returns the person the target text names, or error text. A #handle, then the visible name, then the real name of crew with a record.
/datum/ai_api_watch/proc/find_person(datum/ai_api_tool/watch/tool, query)
	var/mob/living/silicon/viewer = get_viewer()
	var/found = tool.lookup_handle(viewer, query)
	if(!isnull(found))
		if(istext(found))
			return found
		if(isliving(found) && found != viewer)
			return found
		return "[tool.echo_text(query)] is not a person. Give a person's name or the #handle of one."
	var/list/people = list()
	var/list/visible_names = list()
	var/list/real_names = list()
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(candidate == viewer || !(ishuman(candidate) || issilicon(candidate)))
			continue
		people += candidate
		visible_names += candidate.name
		real_names += candidate.real_name
	var/list/hits = ai_api_watch_match(visible_names, query)
	var/list/names = visible_names
	if(!length(hits)) // A masked crew member is still known from the manifest.
		hits = ai_api_watch_match(real_names, query)
		names = real_names
		for(var/index in hits.Copy())
			if(!ishuman(people[index]) || !find_record(real_names[index], GLOB.manifest.general))
				hits -= index
	if(!length(hits))
		return "Nobody is called [tool.echo_text(query)]. Give the full name as the manifest or look shows it, or a #handle."
	if(length(hits) > 1)
		return "[tool.echo_text(query)] matches several people: [list_names(names, hits)]. Use the full name or a #handle."
	return people[hits[1]]

/// Returns the areas the text names (all that share the chosen name), or error text. Only areas with an APC or a camera count, as for area_info.
/datum/ai_api_watch/proc/find_areas(datum/ai_api_tool/watch/tool, query)
	var/list/candidates = list()
	var/list/names = list()
	for(var/area/candidate as anything in get_sorted_areas())
		if(candidate.apc || length(candidate.cameras))
			candidates += candidate
			names += candidate.name
	var/list/hits = ai_api_watch_match(names, query)
	if(!length(hits))
		return "No area with an APC or camera is called [tool.echo_text(query)]. Use an area name as area_info or camera_list shows it."
	var/chosen = names[hits[1]]
	var/list/areas = list()
	for(var/index in hits)
		if(names[index] != chosen)
			return "[tool.echo_text(query)] matches several areas: [list_names(names, hits)]. Use a longer or exact area name."
		if(length(areas) < AI_API_WATCH_MAX_AREAS)
			areas += candidates[index]
	return areas

/// Returns the name for a label from the text the model gave: the text itself, or the thing's name if the text was a handle.
/datum/ai_api_watch/proc/label_for(query, atom/thing)
	var/datum/ai_api_brain/silicon/brain = get_brain()
	return brain.escape_untrusted_text(ai_api_looks_like_handle(query) ? thing.name : query, AI_API_WATCH_MAX_NAME_LENGTH)
