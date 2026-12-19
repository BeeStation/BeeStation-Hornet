/**
 * Shared code of the tools that do what the AI's clicks, HUD buttons and verbs do.
 *
 * Every tool calls the proc the player's input calls, as the AI, so the same checks apply.
 * Not offered to the model itself, only its subtypes are.
 */
/datum/ai_api_tool/awareness/control

/// Returns why the silicon cannot act now, or null if it can. This also spends one action of the rolling control budget.
/datum/ai_api_tool/awareness/control/proc/get_control_problem(mob/living/silicon/viewer, need_eye = TRUE)
	return viewer.ai_api_control_problem(need_eye)

/// Returns the visible things of a type as an assoc list of unique label to thing, nearest to the eye or body first.
/// Only things on tiles the viewer sees and may interact with, which it could click.
/datum/ai_api_tool/awareness/control/proc/get_visible(mob/living/silicon/viewer, thing_type)
	var/datum/ai_api_scan/scan = viewer.ai_api_new_scan()
	var/turf/center = get_turf(viewer.ai_api_view_origin())
	if(!center)
		return list()
	var/list/by_distance = new /list(AI_API_CONTROL_RANGE + 1)
	for(var/turf/seen as anything in RANGE_TURFS(AI_API_CONTROL_RANGE, center))
		if(!scan.can_see_turf(viewer, seen))
			continue
		var/ring = clamp(get_dist(center, seen), 0, AI_API_CONTROL_RANGE) + 1 // get_dist is -1 for the eye's own turf.
		for(var/atom/movable/thing as anything in seen)
			if(istype(thing, thing_type) && thing.invisibility <= viewer.see_invisible && viewer.can_interact_with(thing))
				LAZYADD(by_distance[ring], thing)
	var/list/ordered = list()
	for(var/list/ring_things in by_distance) // Not as anything: empty rings are null.
		ordered += ring_things
	return scan.label(ordered)

/// Returns the visible thing called query, or an error text. noun is what the thing is, for the error.
/datum/ai_api_tool/awareness/control/proc/find_visible(mob/living/silicon/viewer, thing_type, query, noun)
	follow_with_eye(viewer, query)
	var/list/visible = get_visible(viewer, thing_type)
	var/handled = lookup_handle(viewer, query)
	if(!isnull(handled))
		return find_handled(handled, visible, noun)
	var/list/matches = find_matches(assoc_to_keys(visible), query)
	if(!length(matches) && follow_eye_to_unseen(viewer, thing_type, query))
		visible = get_visible(viewer, thing_type)
		matches = find_matches(assoc_to_keys(visible), query)
	if(!length(matches))
		return "No [noun] called \"[query]\" is in view of your eye. [describe_unseen_matches(viewer, thing_type, query)][describe_other_doors(viewer, thing_type, query)]In view: [length(visible) ? describe_candidates(assoc_to_keys(visible)) : "none"]."
	if(length(matches) > 1)
		return "\"[query]\" matches several: [describe_candidates(matches)]. Use a longer name."
	return visible[matches[1]]

/// Returns a sentence, ending in a space, naming the visible doors of another kind that the query names (a firelock given to the airlock tool, or the reverse), or an empty text.
/datum/ai_api_tool/awareness/control/proc/describe_other_doors(mob/living/silicon/viewer, thing_type, query)
	if(!ispath(thing_type, /obj/machinery/door) || thing_type == /obj/machinery/door)
		return ""
	var/list/doors = get_visible(viewer, /obj/machinery/door)
	var/list/others = list()
	for(var/label in find_matches(assoc_to_keys(doors), query))
		if(!istype(doors[label], thing_type))
			others += label
	if(!length(others))
		return ""
	return "[english_list(others)] is a different kind of door: firelocks need firelock_control or cyborg_firelock_control, airlocks door_control or cyborg_door_control. "

/// Returns the machines of the type named like the query that are on a tile (not carried or stored), capped.
/datum/ai_api_tool/awareness/control/proc/get_named_machines(thing_type, query)
	var/list/found = list()
	if(!ispath(thing_type, /obj/machinery))
		return found
	for(var/obj/machinery/machine as anything in SSmachines.get_machines_by_type_and_subtypes(thing_type))
		if(QDELETED(machine) || !isturf(machine.loc) || !length(find_matches(list(machine.name), query)))
			continue
		found += machine
		if(length(found) >= AI_API_CONTROL_MAX_UNSEEN_LISTED)
			break
	return found

/// Moves the AI's eye to the one machine of the type that the query names, when none of that name is in view. Returns TRUE if the eye is there afterwards. Never moves for a cyborg, for no match or for several.
/datum/ai_api_tool/awareness/control/proc/follow_eye_to_unseen(mob/living/silicon/viewer, thing_type, query)
	if(!isAI(viewer))
		return FALSE
	var/list/named = get_named_machines(thing_type, query)
	return length(named) == 1 && follow_eye_to(viewer, named[1])

/// Returns a sentence saying where machines of the type named like the query are, when they exist but are not in view, ending in a space. Empty if there are none.
/datum/ai_api_tool/awareness/control/proc/describe_unseen_matches(mob/living/silicon/viewer, thing_type, query)
	var/list/elsewhere = list()
	for(var/obj/machinery/machine as anything in get_named_machines(thing_type, query))
		elsewhere += "[strip_html_simple(machine.name, AI_API_COORD_MAX_QUERY_LENGTH)] [handle_tag(viewer, machine)] in [ai_api_where_text(machine)]"
	if(!length(elsewhere))
		return ""
	if(isAI(viewer))
		return "Exists elsewhere: [english_list(elsewhere)]. Give one #handle or \"x,y\" and your eye goes there if a camera covers it, then try again. "
	return "Exists elsewhere: [english_list(elsewhere)]. Move there with cyborg_move_to \"x,y\", then try again. "
