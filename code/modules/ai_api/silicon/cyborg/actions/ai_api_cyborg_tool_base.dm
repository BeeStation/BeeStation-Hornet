/**
 * Shared code of the cyborg action tools: finding the cyborg, and turning names the cyborg can see into things.
 *
 * Targets always come from names, never from refs or typepaths. Not offered to the model itself, only its subtypes are.
 */
/datum/ai_api_tool/borg_action

/// Returns the cyborg the brain plays, or null if it does not play one.
/datum/ai_api_tool/borg_action/proc/get_borg(datum/ai_api_brain/brain)
	if(!istype(brain?.pawn, /mob/living/silicon/robot))
		return null
	return brain.pawn

/// Returns the cyborg's task controller, attaching one if it has none yet.
/datum/ai_api_tool/borg_action/proc/get_controller(mob/living/silicon/robot/borg)
	return ai_api_get_cyborg_controller(borg) || ai_api_attach_cyborg_controller(borg)

/// Returns the things the cyborg sees as an assoc list of unique name to atom, nearest first. Mobs and objects only, capped.
/datum/ai_api_tool/borg_action/proc/get_visible(mob/living/silicon/robot/borg)
	var/static/list/ignored_types = typecacheof(list(/obj/effect, /obj/machinery/light, /obj/machinery/camera, /obj/machinery/atmospherics, /obj/structure/cable, /obj/structure/disposalpipe))
	var/list/by_distance = new /list(AI_API_BORG_VIEW_RANGE + 1)
	for(var/atom/movable/thing in view(AI_API_BORG_VIEW_RANGE, borg))
		if(thing == borg || thing.invisibility > borg.see_invisible)
			continue
		if(!ismob(thing) && !isobj(thing))
			continue
		if(is_type_in_typecache(thing, ignored_types))
			continue
		LAZYADD(by_distance[min(get_dist(borg, thing), AI_API_BORG_VIEW_RANGE) + 1], thing)
	var/list/sorted = list()
	for(var/list/ring in by_distance) // Not as anything: empty rings are null, and list += null adds a null.
		sorted += ring
	return label(sorted)

/// Returns an assoc list of unique name to atom for the things, in order, capped.
/datum/ai_api_tool/borg_action/proc/label(list/things)
	var/list/labelled = list()
	for(var/atom/thing as anything in things)
		if(length(labelled) >= AI_API_BORG_MAX_VISIBLE)
			break
		var/base_name = strip_html_simple(thing.name, AI_API_BORG_MAX_QUERY_LENGTH)
		var/label = base_name
		var/suffix = 1
		while(labelled[label])
			suffix++
			label = "[base_name] ([suffix])"
		labelled[label] = thing
	return labelled

/// Returns the names that match the query: the exact name alone if there is one (ignoring case), else every name starting with it.
/datum/ai_api_tool/borg_action/proc/find_matches(list/names, query)
	var/lowered = lowertext(query)
	var/list/prefixed = list()
	for(var/name as anything in names)
		var/lowered_name = lowertext(name)
		if(lowered_name == lowered)
			return list(name)
		if(findtext(lowered_name, lowered) == 1)
			prefixed += name
	return prefixed

/// Returns the matches as text, capped, for an error the model can act on.
/datum/ai_api_tool/borg_action/proc/describe_candidates(list/matches)
	var/list/shown = list()
	for(var/i in 1 to min(length(matches), AI_API_BORG_MAX_CANDIDATES))
		shown += matches[i]
	var/more = length(matches) - length(shown)
	return "[english_list(shown)][more > 0 ? " and [more] more" : ""]"

/// Returns the thing the cyborg sees that the name matches as list(atom, name), or an error result. Check with istype(, /datum/ai_api_tool_result).
/datum/ai_api_tool/borg_action/proc/resolve_visible(mob/living/silicon/robot/borg, query)
	var/list/visible = get_visible(borg)
	var/list/matches = find_matches(assoc_to_keys(visible), query)
	if(!length(matches))
		return error("You can't see anything called \"[query]\". Use look or search to find names.")
	if(length(matches) > 1)
		return error("\"[query]\" matches several things you see: [describe_candidates(matches)]. Use a longer name.")
	var/atom/found = visible[matches[1]]
	return list(found, matches[1])

/// Returns a one-line position for the tool results, like "Medbay (112,98)".
/datum/ai_api_tool/borg_action/proc/describe_location(atom/thing)
	var/turf/place = get_turf(thing)
	if(!place)
		return "nowhere"
	return "[strip_html_simple(get_area_name(thing, TRUE), AI_API_BORG_MAX_QUERY_LENGTH)] ([place.x],[place.y])"
