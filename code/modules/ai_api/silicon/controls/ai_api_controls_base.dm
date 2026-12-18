/**
 * Shared code of the tools that do what the AI's clicks, HUD buttons and verbs do.
 *
 * Every tool calls the proc the player's input calls, as the AI, so the same checks apply.
 * Not offered to the model itself, only its subtypes are.
 */
/datum/ai_api_tool/awareness/control

/// Returns why the AI cannot act now, or null if it can. Like a click, this also uses up the AI's click delay.
/datum/ai_api_tool/awareness/control/proc/get_control_problem(mob/living/silicon/ai/ai, need_eye = TRUE)
	var/problem = get_problem(ai, need_eye)
	if(problem)
		return problem
	if(ai.control_disabled)
		return "Your wireless control is disabled."
	if(world.time <= ai.next_click)
		return "You are acting too fast. Try again in a moment."
	ai.next_click = world.time + AI_API_CONTROL_CLICK_DELAY
	return null

/// Returns the visible things of a type as an assoc list of unique label to thing, nearest to the eye first.
/// Only things on tiles the camera net shows, which the AI could click.
/datum/ai_api_tool/awareness/control/proc/get_visible(mob/living/silicon/ai/ai, thing_type)
	var/turf/center = get_turf(ai.eyeobj)
	if(!center)
		return list()
	var/list/by_distance = new /list(AI_API_CONTROL_RANGE + 1)
	for(var/turf/seen as anything in RANGE_TURFS(AI_API_CONTROL_RANGE, center))
		if(!GLOB.cameranet.checkTurfVis(seen))
			continue
		var/ring = min(get_dist(center, seen), AI_API_CONTROL_RANGE) + 1
		for(var/atom/movable/thing as anything in seen)
			if(istype(thing, thing_type) && thing.invisibility <= ai.see_invisible && ai.can_interact_with(thing))
				LAZYADD(by_distance[ring], thing)
	var/list/ordered = list()
	for(var/list/ring_things in by_distance) // Not as anything: empty rings are null.
		ordered += ring_things
	return new /datum/ai_api_scan().label(ordered)

/// Returns the visible thing called query, or an error text. noun is what the thing is, for the error.
/datum/ai_api_tool/awareness/control/proc/find_visible(mob/living/silicon/ai/ai, thing_type, query, noun)
	var/list/visible = get_visible(ai, thing_type)
	var/list/matches = find_matches(assoc_to_keys(visible), query)
	if(!length(matches))
		return "No [noun] called \"[query]\" is in view of your eye. In view: [length(visible) ? describe_candidates(assoc_to_keys(visible)) : "none"]."
	if(length(matches) > 1)
		return "\"[query]\" matches several: [describe_candidates(matches)]. Use a longer name."
	return visible[matches[1]]
