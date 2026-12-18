/**
 * Walks the cyborg somewhere. The destination is, in this order:
 * - "ai_eye": the tile under the eye of the AI the cyborg is connected to
 * - the name of something the cyborg can see: it walks up beside it
 * - the name of an area: it walks to the open tile of that area nearest to it, and gives up if there is no way
 */
/datum/ai_api_tool/borg_action/move_to
	name = "cyborg_move_to"
	description = "Walk somewhere over time. Destination: the name of something you can see, an area name (you go to its nearest open tile), or \"" + AI_API_BORG_DEST_AI_EYE + "\" for where your AI's eye is. Long trips are walked in hops. Returns at once; you are told when you arrive or fail. Plan with cyborg_route."

/datum/ai_api_tool/borg_action/move_to/build_input_schema()
	return make_schema(list("destination" = text_property("Name of a visible thing, an area name, or \"[AI_API_BORG_DEST_AI_EYE]\".", AI_API_BORG_MAX_QUERY_LENGTH)), list("destination"))

/datum/ai_api_tool/borg_action/move_to/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/destination = get_text_arg(input, "destination", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!destination)
		return error("The \"destination\" argument is missing or empty. Give the name of something you can see, an area name such as \"Medbay\", or \"[AI_API_BORG_DEST_AI_EYE]\".")
	var/list/resolved = resolve_destination(borg, destination)
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/atom/target = resolved[1]
	var/label = resolved[2]
	var/turf/destination_turf = get_turf(target)
	if(!destination_turf || destination_turf.z != borg.z)
		return error("[label] is not on your level, so you cannot walk there. Pick something on your own level.")
	var/distance = get_dist(borg, destination_turf)
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_MOVE, target, "Moving to [label]", "Arrived at [label].", ai_api_cyborg_move_timeout(borg, distance)))
		return error("You cannot go to [label]: it vanished or you cannot start a task now. Pick another destination.")
	var/hops_text = distance > AI_API_BORG_HOP_DISTANCE ? " in hops" : ""
	return success("Moving to [label][hops_text], [distance] tiles away, about [ai_api_cyborg_travel_seconds(borg, distance)]s.")
