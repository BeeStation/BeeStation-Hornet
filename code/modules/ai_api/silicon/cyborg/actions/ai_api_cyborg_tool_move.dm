/**
 * Walks the cyborg somewhere. The destination is, in this order:
 * - "ai_eye": the tile under the eye of the AI the cyborg is connected to
 * - coordinates "x,y" on the cyborg's level
 * - the name of something the cyborg can see: it walks up beside it
 * - the name of an area (matched loosely): it walks to the open tile of that area nearest to it
 *
 * Closed firelocks and bolted airlocks on the way are opened by the walk itself, as a player cyborg would click them.
 */
/datum/ai_api_tool/borg_action/move_to
	name = "cyborg_move_to"
	description = "Walk somewhere over time. Destination: \"x,y\" coordinates (best), a visible thing, an area name, or \"" + AI_API_BORG_DEST_AI_EYE + "\". Opens firelocks and bolted airlocks; long trips go in hops. Returns at once; you are told when you arrive or fail."

/datum/ai_api_tool/borg_action/move_to/build_input_schema()
	return make_schema(list("destination" = text_property("\"x,y\", visible thing, area name or \"[AI_API_BORG_DEST_AI_EYE]\".", AI_API_BORG_MAX_QUERY_LENGTH)), list("destination"))

/datum/ai_api_tool/borg_action/move_to/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/destination = get_text_arg(input, "destination", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!destination)
		return error("[describe_text_arg_problem(input, "destination", AI_API_BORG_MAX_QUERY_LENGTH)] Usage: cyborg_move_to with destination set to coordinates such as \"112,98\", the name of something you can see, an area name such as \"Medbay Central\", or \"[AI_API_BORG_DEST_AI_EYE]\". Find places with cyborg_list_areas.")
	var/list/resolved = resolve_destination(borg, destination)
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/atom/target = resolved[1]
	var/label = resolved[2]
	var/turf/destination_turf = get_turf(target)
	if(!destination_turf || destination_turf.z != borg.z)
		return error("[label] is not on your level, so you cannot walk there. Pick something on your own level.")
	var/straight = get_dist(borg, destination_turf)
	var/datum/ai_api_cyborg_route/plan = ai_api_cyborg_plan_route(borg, destination_turf)
	if(plan.refusal)
		return error("Cannot go to [label]. [plan.refusal]")
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_MOVE, target, "Moving to [label]", "Arrived at [label].", ai_api_cyborg_move_timeout(borg, max(straight, length(plan.path)))))
		return error("You cannot go to [label]: it vanished or you cannot start a task now. Pick another destination.")
	controller.set_route_legs(plan.legs)
	var/steps = length(plan.path)
	var/doors_text = length(plan.legs) ? ", opening [length(plan.legs)] door\s on the way" : ""
	return success("Moving to [label]: [steps] steps ([straight] tiles straight), about [ai_api_cyborg_travel_seconds(borg, steps)]s[doors_text]. You are told when you arrive or fail.")
