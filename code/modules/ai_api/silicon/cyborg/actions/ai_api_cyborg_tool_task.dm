/// Follows a mob the cyborg can see until told to stop.
/datum/ai_api_tool/borg_action/follow
	name = "cyborg_follow"
	description = "Follow a creature you can see, keeping close, until you use cyborg_stop or lose them. Returns at once."

/datum/ai_api_tool/borg_action/follow/build_input_schema()
	return make_schema(list("name" = text_property("Name of a creature you can see.", AI_API_BORG_MAX_QUERY_LENGTH)), list("name"))

/datum/ai_api_tool/borg_action/follow/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_borg(brain)
	if(!borg)
		return error("You have no cyborg body.")
	var/problem = ai_api_cyborg_get_problem(borg)
	if(problem)
		return error(problem)
	var/query = get_text_arg(input, "name", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("Say who to follow.")
	var/list/resolved = resolve_visible(borg, query)
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	if(!ismob(resolved[1]))
		return error("[resolved[2]] is not a creature.")
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller.start_task(AI_API_BORG_TASK_FOLLOW, resolved[1], "Following [resolved[2]]", "Stopped following [resolved[2]].", 0))
		return error("You cannot follow that.")
	return success("Following [resolved[2]]. Use cyborg_stop to stop.")

/// Ends whatever the cyborg is doing.
/datum/ai_api_tool/borg_action/stop
	name = "cyborg_stop"
	description = "Stop moving, following or whatever task you are doing."

/datum/ai_api_tool/borg_action/stop/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_borg(brain)
	if(!borg)
		return error("You have no cyborg body.")
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller.stop_task())
		return success("You were not doing anything.")
	return success("Stopped.")

/// Walks to something and uses the active item on it.
/datum/ai_api_tool/borg_action/use_tool_on
	name = "cyborg_use_tool_on"
	description = "Use your active item on something you can see, the way you would click it: you walk up to it first. Equip an item with cyborg_select_tool. Returns at once; you are told when it is done."

/datum/ai_api_tool/borg_action/use_tool_on/build_input_schema()
	return make_schema(list("target" = text_property("Name of a thing or creature you can see.", AI_API_BORG_MAX_QUERY_LENGTH)), list("target"))

/datum/ai_api_tool/borg_action/use_tool_on/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_borg(brain)
	if(!borg)
		return error("You have no cyborg body.")
	var/problem = ai_api_cyborg_get_problem(borg)
	if(problem)
		return error(problem)
	var/obj/item/active_item = borg.get_active_held_item()
	if(!active_item)
		return error("You have no active item. Equip one with cyborg_select_tool.")
	var/query = get_text_arg(input, "target", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("Say what to use it on.")
	var/list/resolved = resolve_visible(borg, query)
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/item_name = strip_html_simple(active_item.name, AI_API_BORG_MAX_QUERY_LENGTH)
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller.start_task(AI_API_BORG_TASK_USE, resolved[1], "Using [item_name] on [resolved[2]]", "Used [item_name] on [resolved[2]].", AI_API_BORG_USE_TIMEOUT))
		return error("You cannot use anything on that.")
	return success("Going to use [item_name] on [resolved[2]].")
