// What a tool does with the handles of its brain: show them in results and take them as targets.

/// Returns the handle of the thing for a result, as "[#12]", or an empty text if the viewer's brain has no table.
/datum/ai_api_tool/proc/handle_tag(mob/viewer, atom/thing)
	return ai_api_handle_tag(ai_api_handle_table_of(viewer), thing)

/**
 * Looks the query up as a handle. Returns null if it is not shaped like one (the tool goes on with names), the live thing
 * if it is one, or error text if no such thing exists any more. The thing is only a candidate: the caller still checks
 * that the viewer may see and reach it, as it does for a name.
 */
/datum/ai_api_tool/proc/lookup_handle(mob/viewer, query)
	var/handle = ai_api_extract_handle(query)
	if(!handle)
		return null
	var/atom/thing = ai_api_handle_table_of(viewer)?.resolve(handle)
	if(!thing)
		return "Handle [handle] is gone: it was never issued, was dropped, or its thing no longer exists. Search again (look or search_view) for a new handle."
	return thing

/// Returns the thing a handle names if it is among the candidates (an assoc list of label to thing the viewer may use), else error text. found is the result of lookup_handle.
/datum/ai_api_tool/proc/find_handled(found, list/candidates, noun = "thing")
	if(istext(found))
		return found
	for(var/label in candidates)
		if(candidates[label] == found)
			return found
	var/atom/thing = found
	return "[thing.name] is not a [noun] in view right now: it is in [ai_api_where_text(thing)], out of sight, not covered by a camera or not the right kind. A cyborg can go there with cyborg_move_to \"x,y\". Or search again for a fresh handle."
