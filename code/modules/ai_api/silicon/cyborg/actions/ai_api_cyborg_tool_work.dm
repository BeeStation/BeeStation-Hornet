/// Works through every visible thing with a name, nearest first.
/datum/ai_api_tool/borg_action/use_on_all
	name = "cyborg_use_on_all"
	description = "Use active item once on each visible thing with this name, nearest first (mop tiles, fix lights). Objects only; max 15, gives up after 3 minutes. Returns at once."

/datum/ai_api_tool/borg_action/use_on_all/build_input_schema()
	return make_schema(list("name" = text_property("Name as cyborg_look shows it; exact, else prefix match.", AI_API_BORG_MAX_QUERY_LENGTH)), list("name"))

/datum/ai_api_tool/borg_action/use_on_all/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/obj/item/active_item = borg.get_active_held_item()
	if(!active_item)
		return error("You have no active item. Equip one with cyborg_select_tool first, using a name from cyborg_status.")
	var/query = get_text_arg(input, "name", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("The \"name\" argument is missing or empty. Give the name of the objects to work on, as cyborg_look or cyborg_search shows it.")
	var/list/targets = find_targets(borg, query)
	if(!length(targets))
		return error("You can't see any objects called \"[strip_html_simple(query, AI_API_BORG_MAX_QUERY_LENGTH)]\". [describe_suggestions(assoc_to_keys(get_visible(borg)))] Names must match the start of an object's name; creatures are not allowed here.")
	var/item_name = strip_html_simple(active_item.name, AI_API_BORG_MAX_QUERY_LENGTH)
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_USE_ALL, targets[1], "Using [item_name] on every [query] ([length(targets)])", "Done.", AI_API_BORG_USE_ALL_TIMEOUT))
		return error("You cannot work on those now: they vanished or no task could be started. Check cyborg_look and try again.")
	controller.begin_use_all(targets, query)
	return success("Going to use [item_name] on [length(targets)] x [query], nearest first.")

/// Returns the visible objects the query matches, nearest first, capped. An exact name wins over names that only start with it.
/datum/ai_api_tool/borg_action/use_on_all/proc/find_targets(mob/living/silicon/robot/borg, query)
	var/lowered = LOWER_TEXT(query)
	var/list/exact = list()
	var/list/prefixed = list()
	for(var/obj/thing in view(AI_API_BORG_VIEW_RANGE, borg))
		if(thing.invisibility > borg.see_invisible)
			continue
		var/lowered_name = LOWER_TEXT(thing.name)
		if(lowered_name == lowered)
			exact += thing
		else if(findtext(lowered_name, lowered) == 1)
			prefixed += thing
	var/list/matched = length(exact) ? exact : prefixed
	var/list/nearest = list()
	while(length(matched) && length(nearest) < AI_API_BORG_USE_ALL_MAX)
		var/atom/closest = matched[1]
		for(var/atom/candidate as anything in matched)
			if(get_dist(borg, candidate) < get_dist(borg, closest))
				closest = candidate
		matched -= closest
		nearest += closest
	return nearest

/// Walks up to something and grabs it so that moving drags it along.
/datum/ai_api_tool/borg_action/pull
	name = "cyborg_pull"
	description = "Walk up to a visible creature or object and pull it; cyborg_move_to then drags it. Stop with cyborg_stop_pulling. Returns at once."

/datum/ai_api_tool/borg_action/pull/build_input_schema()
	return make_schema(list("target" = text_property("Name of a creature or object you can see.", AI_API_BORG_MAX_QUERY_LENGTH)), list("target"))

/datum/ai_api_tool/borg_action/pull/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/list/resolved = resolve_named_target(borg, input, "target", "Say what to pull.")
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/atom/movable/target = resolved[1]
	if(target.anchored)
		return error("[resolved[2]] is fixed in place and cannot be pulled. Name something loose, or use cyborg_use_tool_on to work on it.")
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_PULL, target, "Going to pull [resolved[2]]", "You are pulling [resolved[2]]. Moving now drags it along.", AI_API_BORG_PULL_TIMEOUT))
		return error("You cannot pull [resolved[2]]: it vanished or no task could be started. Check cyborg_look and try again.")
	return success("Going to pull [resolved[2]].")

/// Lets go of what the cyborg pulls.
/datum/ai_api_tool/borg_action/stop_pulling
	name = "cyborg_stop_pulling"
	description = "Let go of whatever you are pulling."

/datum/ai_api_tool/borg_action/stop_pulling/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	if(!borg.pulling)
		return success("You are not pulling anything.")
	borg.stop_pulling()
	return success("You let go.")
