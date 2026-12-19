/// Starts tracking a mob through the AI's own tracking code.
/datum/ai_api_tool/awareness/camera_track
	name = "camera_track"
	description = "Track a creature on camera; your eye follows. Only creatures a player AI could track. Without a suit sensor, waits a few seconds for them to hold still."

/datum/ai_api_tool/awareness/camera_track/build_input_schema()
	return make_schema(list("name" = text_property("Creature name (unique prefix) or #handle.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("name"))

/datum/ai_api_tool/awareness/camera_track/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_problem(ai)
	if(problem)
		return error(problem)
	var/query = get_text_arg(input, "name", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("No name was given. Set name to a creature from the trackable list; an invalid name lists who is trackable.")
	var/list/trackable = get_trackable(ai)
	var/mob/living/target = resolve_target(ai, trackable, query)
	if(istext(target))
		return error(target)
	var/target_name = ai_api_display_name(target.name)
	ai.attempt_track(target)
	if(ai.ai_tracking_target == target)
		var/gear = describe_gear(target)
		return success("Now tracking [target_name]. Your eye is in [get_eye_area_name(ai)].[gear ? " [gear]" : ""]")
	return success("Acquiring [target_name]. If they do not hold still and the track does not start, try again.")

/// Returns the creature the query names, as a #handle (from camera_search or look) or a name, or error text if it names none or several, or none the AI can track.
/datum/ai_api_tool/awareness/camera_track/proc/resolve_target(mob/living/silicon/ai/ai, list/trackable, query)
	var/handled = lookup_handle(ai, query)
	if(!isnull(handled))
		return find_handled(handled, trackable, "trackable creature")
	var/list/matches = find_matches(assoc_to_keys(trackable), query)
	if(!length(matches))
		return "Nobody trackable is called \"[query]\". Trackable now: [length(trackable) ? describe_candidates(assoc_to_keys(trackable)) : "nobody"]. A #handle from camera_search also works."
	if(length(matches) > 1)
		return "\"[query]\" matches several creatures: [describe_candidates(matches)]. Use a longer name."
	var/mob/living/target = trackable[matches[1]]
	return QDELETED(target) ? "[matches[1]] no longer exists. Call camera_track again with a current name." : target

/// Returns the mobs the AI can track as an assoc list of unique name to mob, humans first. Uses the same can_track check as the player's track list.
/datum/ai_api_tool/awareness/camera_track/proc/get_trackable(mob/living/silicon/ai/ai)
	var/list/humans = list()
	var/list/others = list()
	var/list/taken_names = list()
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(!candidate.can_track(ai))
			continue
		var/unique_name = candidate.name
		var/suffix = 1
		while(taken_names[unique_name])
			suffix++
			unique_name = "[candidate.name] ([suffix])"
		taken_names[unique_name] = TRUE
		if(ishuman(candidate))
			humans[unique_name] = candidate
		else
			others[unique_name] = candidate
	return humans + others

/// Stops tracking.
/datum/ai_api_tool/awareness/camera_track_stop
	name = "camera_track_stop"
	description = "Stop tracking. Your eye stays put."

/datum/ai_api_tool/awareness/camera_track_stop/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	if(!ai.ai_tracking_target)
		return error("You are not tracking anyone, so there is nothing to stop. Use camera_track to start.")
	ai.ai_stop_tracking()
	return success("Stopped tracking.")
