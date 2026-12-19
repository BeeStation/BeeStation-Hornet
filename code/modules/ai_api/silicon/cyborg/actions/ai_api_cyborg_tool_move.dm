/**
 * Walks the cyborg somewhere. The destination is, in this order:
 * - "ai_eye": the tile under the eye of the AI the cyborg is connected to
 * - coordinates "x,y" on the cyborg's level
 * - the name of something the cyborg can see: it walks up beside it
 * - the name of an area (matched loosely): it walks to the open tile of that area nearest to it
 *
 * Closed firelocks and bolted airlocks on the way are opened by the walk itself, as a player cyborg would click them.
 * Space is crossed where the cyborg can push off or has thrusters (switched on for the walk). If the destination cannot
 * be reached at all, the cyborg walks to the nearest tile it can reach and says what is in the way.
 */
/datum/ai_api_tool/borg_action/move_to
	name = "cyborg_move_to"
	description = "Walk somewhere over time. Destination: \"x,y\" (best), visible thing, area name or \"" + AI_API_BORG_DEST_AI_EYE + "\". Opens firelocks and bolted airlocks; long trips go in hops. Returns at once; told on arrival or failure."

/datum/ai_api_tool/borg_action/move_to/build_input_schema()
	return make_schema(list("destination" = text_property("\"x,y\", visible thing, area name or \"[AI_API_BORG_DEST_AI_EYE]\".", AI_API_BORG_MAX_QUERY_LENGTH)), list("destination"))

/datum/ai_api_tool/borg_action/move_to/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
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
	ai_api_cyborg_cancel_plans(borg) // A new order replaces the old route search.
	var/queued = ai_api_cyborg_plan_then(borg, destination_turf, CALLBACK(src, PROC_REF(start_walk), borg, target, label, straight))
	if(istext(queued))
		return error(queued)
	return success("Route search queued: you start moving to [label] when it finishes, and you are told if there is no way.")

/// Starts the walk once its route is planned. Returns what the cyborg is told: the walk begun, or why there is no way.
/datum/ai_api_tool/borg_action/move_to/proc/start_walk(mob/living/silicon/robot/borg, atom/target, label, straight, datum/ai_api_cyborg_route/plan)
	if(plan.refusal)
		return "Cannot go to [label]. [plan.refusal]"
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	var/atom/walk_target = plan.partial_to || target
	var/success_text = plan.partial_to ? "Arrived at [ai_api_cyborg_coordinate_text(plan.partial_to)], the closest reachable tile to [label]. Blocked by: [plan.blocker]" : "Arrived at [label]."
	if(QDELETED(walk_target) || !controller?.start_task(AI_API_BORG_TASK_MOVE, walk_target, "Moving to [label]", success_text, ai_api_cyborg_move_timeout(borg, max(straight, length(plan.path)))))
		return "You cannot go to [label]: it vanished or you cannot start a task now. Pick another destination."
	controller.set_route_plan(plan)
	var/switched_on = plan.needs_thrusters() && ai_api_cyborg_prepare_thrusters(borg)
	var/steps = length(plan.path)
	var/doors_text = length(plan.legs) ? ", opening [length(plan.legs)] door\s on the way" : ""
	var/walk_text = "[steps] steps ([straight] tiles straight), about [ai_api_cyborg_travel_seconds(borg, steps)]s[doors_text]."
	if(plan.partial_to)
		return "[plan.describe_partial()] Walking there: [walk_text][plan.describe_crossings(switched_on)] You are told when you arrive or fail."
	return "Moving to [label]: [walk_text][plan.describe_crossings(switched_on)] You are told when you arrive or fail."
