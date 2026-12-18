/// Starts tracking a mob through the AI's own tracking code.
/datum/ai_api_tool/awareness/camera_track
	name = "camera_track"
	description = "Track a creature on camera, as the track command does. Your eye then follows them. Only creatures a player AI could track are accepted. Without a suit sensor, tracking waits a few seconds for them to hold still."

/datum/ai_api_tool/awareness/camera_track/build_input_schema()
	return make_schema(list("name" = text_property("Name of the creature, matched exactly or by a unique start of the name.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("name"))

/datum/ai_api_tool/awareness/camera_track/execute(datum/ai_api_brain/brain, list/input)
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
	var/list/matches = find_matches(assoc_to_keys(trackable), query)
	if(!length(matches))
		return error("Nobody trackable is called \"[query]\". Trackable now: [length(trackable) ? describe_candidates(assoc_to_keys(trackable)) : "nobody"].")
	if(length(matches) > 1)
		return error("\"[query]\" matches several creatures: [describe_candidates(matches)]. Use a longer name.")
	var/mob/living/target = trackable[matches[1]]
	if(QDELETED(target))
		return error("[matches[1]] no longer exists. Call camera_track again with a current name.")
	ai.attempt_track(target)
	if(ai.ai_tracking_target == target)
		return success("Now tracking [matches[1]]. Your eye is in [get_eye_area_name(ai)].")
	return success("Acquiring [matches[1]]. If they do not hold still and the track does not start, try again.")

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
	description = "Stop tracking the creature you are following. Your eye stays where it is."

/datum/ai_api_tool/awareness/camera_track_stop/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	if(!ai.ai_tracking_target)
		return error("You are not tracking anyone, so there is nothing to stop. Use camera_track to start.")
	ai.ai_stop_tracking()
	return success("Stopped tracking.")
