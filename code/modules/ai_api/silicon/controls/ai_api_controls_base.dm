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
	if(!length(matches))
		return "No [noun] called \"[query]\" is in view of your eye. In view: [length(visible) ? describe_candidates(assoc_to_keys(visible)) : "none"]."
	if(length(matches) > 1)
		return "\"[query]\" matches several: [describe_candidates(matches)]. Use a longer name."
	return visible[matches[1]]
