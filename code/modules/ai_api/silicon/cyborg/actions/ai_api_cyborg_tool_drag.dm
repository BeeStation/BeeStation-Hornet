/**
 * Takes a person (or thing) to a place by pulling it: the one-call version of cyborg_pull then cyborg_move_to.
 *
 * It starts the ordinary pull task and remembers the destination. When the cyborg holds the target, the pull
 * task starts the ordinary move task (see continue_drag), so the destination is resolved by the move tool's own
 * resolver and walked by the move task.
 */
/datum/ai_api_tool/borg_action/drag_to
	name = "cyborg_drag_to"
	description = "Recover someone: walk up to a creature or object you can see, grab it and drag it to a destination (a visible thing, an area name such as \"Medbay\", or \"ai_eye\"). Returns at once; you are told when you arrive with it or fail, and whether you still hold it. Let go with cyborg_stop_pulling."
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
		"target" = text_property("Name of the creature or object you can see to drag.", AI_API_BORG_MAX_QUERY_LENGTH),
		"destination" = text_property("Where to take it: the name of a visible thing, an area name such as \"Medbay\", or \"[AI_API_BORG_DEST_AI_EYE]\".", AI_API_BORG_MAX_QUERY_LENGTH),
	), list("target", "destination"))

/datum/ai_api_tool/borg_action/drag_to/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/list/resolved = resolve_named_target(borg, input, "target", "Say who or what to drag.")
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/atom/movable/target = resolved[1]
	var/target_name = resolved[2]
	if(target.anchored)
		return error("[target_name] is fixed in place and cannot be dragged. Name something loose.")
	var/destination_text = get_text_arg(input, "destination", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!destination_text)
		return error("[describe_text_arg_problem(input, "destination", AI_API_BORG_MAX_QUERY_LENGTH)] Give an area name such as \"Medbay\", the name of something you can see, or \"[AI_API_BORG_DEST_AI_EYE]\".")
	var/list/destination = destination_resolver.resolve_destination(borg, destination_text)
	if(istype(destination, /datum/ai_api_tool_result))
		return destination
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_PULL, target, "Going to grab [target_name] to drag it to [destination[2]]", "You hold [target_name].", AI_API_BORG_PULL_TIMEOUT))
		return error("You cannot drag [target_name]: it vanished or no task could be started. Check cyborg_look and try again.")
	controller.begin_drag(destination[1], destination[2], target_name)
	return success("Going to [target_name], then dragging it to [destination[2]]. You are told when you arrive or fail.")
