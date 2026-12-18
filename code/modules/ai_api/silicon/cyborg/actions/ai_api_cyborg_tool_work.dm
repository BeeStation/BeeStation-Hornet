/// Works through every visible thing with a name, nearest first.
/datum/ai_api_tool/borg_action/use_on_all
	name = "cyborg_use_on_all"
	description = "Use your active item once on each thing you can see with this name, nearest first: for example mop every dirty tile, fix every broken light, weld every vent. Objects only. You walk to each one. Does at most 15 and gives up after 3 minutes. Returns at once; you are told how many were done."

/datum/ai_api_tool/borg_action/use_on_all/build_input_schema()
	return make_schema(list("name" = text_property("Name of the things to work on, as cyborg_look shows it. Matches the exact name, else names starting with it.", AI_API_BORG_MAX_QUERY_LENGTH)), list("name"))

/datum/ai_api_tool/borg_action/use_on_all/execute(datum/ai_api_brain/brain, list/input)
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
	var/lowered = lowertext(query)
	var/list/exact = list()
	var/list/prefixed = list()
	for(var/obj/thing in view(AI_API_BORG_VIEW_RANGE, borg))
		if(thing.invisibility > borg.see_invisible)
			continue
		var/lowered_name = lowertext(thing.name)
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
	description = "Walk up to a creature or object you can see and start pulling it. While you pull, cyborg_move_to drags it along: for example take an injured person to medbay. Stop with cyborg_stop_pulling. Returns at once; you are told when you hold it."

/datum/ai_api_tool/borg_action/pull/build_input_schema()
	return make_schema(list("target" = text_property("Name of a creature or object you can see.", AI_API_BORG_MAX_QUERY_LENGTH)), list("target"))

/datum/ai_api_tool/borg_action/pull/execute(datum/ai_api_brain/brain, list/input)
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
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	if(!borg.pulling)
		return success("You are not pulling anything.")
	borg.stop_pulling()
	return success("You let go.")

/// Stays where the cyborg is for a while.
/datum/ai_api_tool/borg_action/wait
	name = "cyborg_wait"
	description = "Stay on your current tile for a number of seconds, for example to guard a spot or wait for someone. You walk back if pushed away. Returns at once; you are told when the time is up. Any new task or cyborg_stop ends it."

/datum/ai_api_tool/borg_action/wait/build_input_schema()
	return make_schema(list("seconds" = number_property("How long to wait, in seconds.", 1, AI_API_BORG_WAIT_MAX_SECONDS)), list("seconds"))

/datum/ai_api_tool/borg_action/wait/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/seconds = get_number_arg(input, "seconds", 1, AI_API_BORG_WAIT_MAX_SECONDS)
	if(isnull(seconds))
		return error("The \"seconds\" argument must be a number from 1 to [AI_API_BORG_WAIT_MAX_SECONDS].")
	var/turf/here = get_turf(borg)
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_WAIT, here, "Waiting here", "Finished waiting.", seconds SECONDS + AI_API_BORG_WAIT_SLACK))
		return error("You cannot wait here: no task could be started. Try again in a moment.")
	controller.set_blackboard_key(BB_API_BORG_WAIT_UNTIL, world.time + seconds SECONDS)
	return success("Waiting here for [seconds] seconds.")
