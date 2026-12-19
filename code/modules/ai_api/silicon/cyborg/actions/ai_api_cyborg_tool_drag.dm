/**
 * Takes a person (or thing) to a place by pulling it: the one-call version of cyborg_pull then cyborg_move_to.
 *
 * It starts the ordinary pull task and remembers the destination. When the cyborg holds the target, the pull
 * task starts the ordinary move task (see continue_drag), so the destination is resolved by the move tool's own
 * resolver and walked by the move task, which opens the doors on the way.
 */
/datum/ai_api_tool/borg_action/drag_to
	name = "cyborg_drag_to"
	description = "Walk to a visible creature or object (name or \"x,y\"), grab it, drag it to a destination (\"x,y\", area, visible thing or \"" + AI_API_BORG_DEST_AI_EYE + "\"). Returns at once; told on arrival or failure. Release: cyborg_stop_pulling."
	/// Resolves the destination text exactly as cyborg_move_to does.
	var/datum/ai_api_tool/borg_action/move_to/destination_resolver

/datum/ai_api_tool/borg_action/drag_to/New()
	. = ..()
	destination_resolver = new

/datum/ai_api_tool/borg_action/drag_to/Destroy()
	QDEL_NULL(destination_resolver)
	return ..()

/datum/ai_api_tool/borg_action/drag_to/build_input_schema()
	return make_schema(list(
		"target" = text_property("Visible creature or object, or \"x,y\".", AI_API_BORG_MAX_QUERY_LENGTH),
		"destination" = text_property("\"x,y\", area name, visible thing or \"[AI_API_BORG_DEST_AI_EYE]\".", AI_API_BORG_MAX_QUERY_LENGTH),
	), list("target", "destination"))

/datum/ai_api_tool/borg_action/drag_to/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/list/resolved = resolve_victim(borg, input)
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/atom/movable/target = resolved[1]
	var/target_name = resolved[2]
	if(target.anchored)
		return error("[target_name] is fixed in place and cannot be dragged. Name something loose.")
	var/destination_text = get_text_arg(input, "destination", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!destination_text)
		return error("[describe_text_arg_problem(input, "destination", AI_API_BORG_MAX_QUERY_LENGTH)] Usage: cyborg_drag_to with target (who to drag) and destination: coordinates such as \"112,98\", an area name such as \"Medbay Central\", the name of something you can see, or \"[AI_API_BORG_DEST_AI_EYE]\".")
	var/list/destination = destination_resolver.resolve_destination(borg, destination_text)
	if(istype(destination, /datum/ai_api_tool_result))
		return destination
	var/atom/destination_atom = destination[1]
	ai_api_cyborg_cancel_plans(borg)
	var/queued = ai_api_cyborg_plan_then(borg, get_turf(destination_atom), CALLBACK(src, PROC_REF(start_drag), borg, target, target_name, destination_atom, destination[2]))
	if(istext(queued))
		return error(queued)
	return success("Route search queued: once the way to [destination[2]] is planned you go to [target_name] and drag it there. You are told if there is no way.")

/// Starts the grab once the way to the destination is planned. Returns what the cyborg is told.
/datum/ai_api_tool/borg_action/drag_to/proc/start_drag(mob/living/silicon/robot/borg, atom/movable/target, target_name, atom/destination_atom, destination_label, datum/ai_api_cyborg_route/plan)
	if(plan.refusal)
		return "Cannot drag [target_name] to [destination_label]. [plan.refusal]"
	if(plan.partial_to)
		return "Cannot drag [target_name] all the way to [destination_label]. [plan.describe_partial(TRUE)] Pick a destination you can reach, or open the way first."
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(QDELETED(target) || QDELETED(destination_atom) || !controller?.start_task(AI_API_BORG_TASK_PULL, target, "Going to grab [target_name] to drag it to [destination_label]", "You hold [target_name].", AI_API_BORG_PULL_TIMEOUT))
		return "You cannot drag [target_name]: it vanished or no task could be started. Check cyborg_look and try again."
	controller.begin_drag(destination_atom, destination_label, target_name)
	var/steps = length(plan.path)
	return "Going to [target_name], then dragging it to [destination_label]: about [steps] steps from here, [ai_api_cyborg_travel_seconds(borg, steps)]s of walking plus the grab. You are told when you arrive or fail."

/// Returns list(target, name) of the thing to drag, named or given by the coordinates of the tile it is on, or an error result.
/datum/ai_api_tool/borg_action/drag_to/proc/resolve_victim(mob/living/silicon/robot/borg, list/input)
	var/query = get_text_arg(input, "target", AI_API_BORG_MAX_QUERY_LENGTH)
	var/list/parsed = ai_api_cyborg_parse_coordinates(query)
	if(!parsed)
		return resolve_named_target(borg, input, "target", "Say who or what to drag, by name or by coordinates such as \"112,98\".")
	var/list/clamped = ai_api_cyborg_clamp_coordinates(parsed)
	var/turf/tile = locate(clamped[1], clamped[2], borg.z)
	var/list/visible = get_visible(borg)
	var/atom/movable/found
	var/found_name
	for(var/thing_name in visible)
		var/atom/movable/thing = visible[thing_name]
		if(get_turf(thing) != tile || (found && (ismob(found) || !ismob(thing))))
			continue
		found = thing
		found_name = thing_name
	if(!found)
		return error("Nothing you can see stands at ([clamped[1]],[clamped[2]]). Walk closer, or name it: cyborg_look and cyborg_search list names with their coordinates.")
	return list(found, "[found_name] ([clamped[1]],[clamped[2]])")
