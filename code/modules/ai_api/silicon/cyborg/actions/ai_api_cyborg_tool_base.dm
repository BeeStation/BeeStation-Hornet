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
		LAZYADD(by_distance[clamp(get_dist(borg, thing), 0, AI_API_BORG_VIEW_RANGE) + 1], thing)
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
/datum/ai_api_tool/borg_action/proc/describe_candidates(list/matches, limit = AI_API_BORG_MAX_CANDIDATES)
	var/list/shown = list()
	for(var/i in 1 to min(length(matches), limit))
		shown += matches[i]
	var/more = length(matches) - length(shown)
	return "[english_list(shown)][more > 0 ? " and [more] more" : ""]"

/// Returns a sentence listing a few of the names, to help the model pick a valid one after a name matched nothing.
/datum/ai_api_tool/borg_action/proc/describe_suggestions(list/names, nothing_text = "You can see nothing around you.")
	if(!length(names))
		return nothing_text
	return "Visible near you: [describe_candidates(names, AI_API_BORG_MAX_SUGGESTIONS)]."

/// Returns the thing the cyborg sees that the name matches as list(atom, name), or an error result. Check with istype(, /datum/ai_api_tool_result).
/datum/ai_api_tool/borg_action/proc/resolve_visible(mob/living/silicon/robot/borg, query)
	var/list/visible = get_visible(borg)
	var/handled = lookup_handle(borg, query)
	if(!isnull(handled))
		var/atom/found_by_handle = find_handled(handled, visible)
		if(istext(found_by_handle))
			return error(found_by_handle)
		return list(found_by_handle, strip_html_simple(found_by_handle.name, AI_API_BORG_MAX_QUERY_LENGTH))
	var/list/matches = find_matches(assoc_to_keys(visible), query)
	if(!length(matches))
		return error("Nothing you can see is called \"[strip_html_simple(query, AI_API_BORG_MAX_QUERY_LENGTH)]\". [describe_suggestions(assoc_to_keys(visible))] Use cyborg_look or cyborg_search for more names.")
	if(length(matches) > 1)
		return error("\"[strip_html_simple(query, AI_API_BORG_MAX_QUERY_LENGTH)]\" matches several things you see: [describe_candidates(matches)]. Repeat it with a longer, exact name.")
	var/atom/found = visible[matches[1]]
	return list(found, matches[1])

/// Returns a one-line position for the tool results, like "Medbay (112,98)".
/datum/ai_api_tool/borg_action/proc/describe_location(atom/thing)
	var/turf/place = get_turf(thing)
	if(!place)
		return "nowhere"
	return "[strip_html_simple(get_area_name(thing, TRUE), AI_API_BORG_MAX_QUERY_LENGTH)] ([place.x],[place.y])"

/// Returns the cyborg the brain plays if it can act now, or an error result. Check with istype(, /datum/ai_api_tool_result).
/datum/ai_api_tool/borg_action/proc/get_ready_borg(datum/ai_api_brain/brain)
	var/mob/living/silicon/robot/borg = get_borg(brain)
	if(!borg)
		return error("You have no cyborg body, so you cannot use cyborg tools.")
	var/problem = ai_api_cyborg_get_problem(borg)
	if(problem)
		return error(problem)
	return borg

/// Returns the cyborg the brain plays if it has charge, or an error result. For tools that work even when the cyborg is otherwise hindered.
/datum/ai_api_tool/borg_action/proc/get_charged_borg(datum/ai_api_brain/brain)
	var/mob/living/silicon/robot/borg = get_borg(brain)
	if(!borg)
		return error("You have no cyborg body.")
	if(!borg.cell || borg.cell.charge <= 0)
		return error(AI_API_BORG_NO_CHARGE_TEXT)
	return borg

/// Returns list(target, label) of the thing or creature the named query matches among what the cyborg sees, or an error result.
/datum/ai_api_tool/borg_action/proc/resolve_named_target(mob/living/silicon/robot/borg, list/input, key, missing_text)
	var/query = get_text_arg(input, key, AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, key, AI_API_BORG_MAX_QUERY_LENGTH)] [missing_text] Use a name from cyborg_look or cyborg_search.")
	return resolve_visible(borg, query)
