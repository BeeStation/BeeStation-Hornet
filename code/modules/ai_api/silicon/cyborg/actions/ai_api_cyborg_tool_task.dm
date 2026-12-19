/// Follows a mob the cyborg can see until told to stop.
/datum/ai_api_tool/borg_action/follow
	name = "cyborg_follow"
	description = "Follow a visible creature closely until cyborg_stop or lost. Returns at once."

/datum/ai_api_tool/borg_action/follow/build_input_schema()
	return make_schema(list("name" = text_property("Name of a creature you can see.", AI_API_BORG_MAX_QUERY_LENGTH)), list("name"))

/datum/ai_api_tool/borg_action/follow/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/list/resolved = resolve_named_target(borg, input, "name", "Say who to follow.")
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	if(!ismob(resolved[1]))
		return error("[resolved[2]] is not a creature, so you cannot follow it. Use cyborg_move_to to walk to an object, or name a creature from cyborg_look.")
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_FOLLOW, resolved[1], "Following [resolved[2]]", "Stopped following [resolved[2]].", 0))
		return error("You cannot follow [resolved[2]]: it vanished or you cannot start a task now. Check cyborg_look and try again.")
	return success("Started: following [resolved[2]]. [controller.take_replaced_note()] Use cyborg_stop to stop.")

/// Ends whatever the cyborg is doing.
/datum/ai_api_tool/borg_action/stop
	name = "cyborg_stop"
	description = "Cancel the running task at once; says what was cancelled and where you stopped. Instant tools never cancel it."

/datum/ai_api_tool/borg_action/stop/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.stop_task())
		return success("No task was running, so nothing was cancelled.")
	return success(controller.take_last_result())

/// Walks to something and uses the active item on it.
/datum/ai_api_tool/borg_action/use_tool_on
	name = "cyborg_use_tool_on"
	description = "Use your active item on a visible thing, or the tile in a direction or \"here\"; walks up first. Equip with cyborg_select_tool. Returns at once."

/datum/ai_api_tool/borg_action/use_tool_on/build_input_schema()
	return make_schema(list("target" = text_property("Visible thing, or a direction or \"here\" for that tile.", AI_API_BORG_MAX_QUERY_LENGTH)), list("target"))

/datum/ai_api_tool/borg_action/use_tool_on/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/obj/item/active_item = borg.get_active_held_item()
	if(!active_item)
		return error("You have no active item. Equip one with cyborg_select_tool first, using a name from cyborg_status.")
	var/list/resolved = resolve_turf_target(borg, input)
	if(!resolved)
		resolved = resolve_named_target(borg, input, "target", "Say what to use it on.")
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/item_name = strip_html_simple(active_item.name, AI_API_BORG_MAX_QUERY_LENGTH)
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_USE, resolved[1], "Using [item_name] on [resolved[2]]", "Used [item_name] on [resolved[2]].", AI_API_BORG_USE_TIMEOUT))
		return error("You cannot use [item_name] on [resolved[2]]: it vanished or you cannot start a task now. Check cyborg_look and try again.")
	return success("Started: going to use [item_name] on [resolved[2]]. [controller.take_replaced_note()]")

/// How often a running cyborg_wait looks for a finished task or a new event.
#define AI_API_BORG_WAIT_POLL (0.5 SECONDS)

/// Waits without ever touching the running task.
/datum/ai_api_tool/borg_action/wait
	name = "cyborg_wait"
	description = "Pause up to some seconds, keeping the task. Ends on task end or a new event; refused while events are unread. To await a reply, end your turn instead."

/datum/ai_api_tool/borg_action/wait/build_input_schema()
	return make_schema(list("seconds" = number_property("Longest wait, seconds.", 1, AI_API_BORG_WAIT_MAX_SECONDS)), list("seconds"))

/datum/ai_api_tool/borg_action/wait/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/seconds = get_number_arg(input, "seconds", 1, AI_API_BORG_WAIT_MAX_SECONDS)
	if(isnull(seconds))
		return error("The \"seconds\" argument must be a number from 1 to [AI_API_BORG_WAIT_MAX_SECONDS].")
	var/unread = describe_unread(brain)
	if(unread)
		return error(unread)
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	var/had_task = !isnull(controller?.task_kind)
	var/datum/ai_api_event/last_event_before = get_last_event(brain)
	var/deadline = world.time + seconds SECONDS
	while(world.time < deadline)
		sleep(AI_API_BORG_WAIT_POLL)
		if(QDELETED(borg) || QDELETED(brain))
			return error("You or your brain no longer exist, so the wait ended.")
		if(had_task && !controller.task_kind)
			return success("Your task ended after [get_waited_text(deadline, seconds)]: [controller.take_last_result() || "it was stopped"]")
		if(get_last_event(brain) != last_event_before)
			return success("Interrupted after [get_waited_text(deadline, seconds)]: a new [get_last_event(brain)?.kind || "unknown"] event arrived. End your turn to read it. [get_task_note(controller)]")
		if(ai_api_cyborg_get_problem(borg))
			return error("The wait ended because you cannot act now: [ai_api_cyborg_get_problem(borg)]")
	return success("Waited [seconds] seconds. [get_task_note(controller)] Radio replies and task results arrive as events: end your turn to hear them instead of waiting again.")

/// Returns the text that refuses a wait because events are queued that the model has not read yet, or null if there are none. Events that only inform do not count.
/datum/ai_api_tool/borg_action/wait/proc/describe_unread(datum/ai_api_brain/brain)
	var/list/unread = list()
	for(var/datum/ai_api_event/event as anything in brain.events)
		if(!event.info_only)
			unread += event
	if(!length(unread))
		return null
	var/datum/ai_api_event/newest = unread[length(unread)]
	return "You have [length(unread)] unread event[length(unread) == 1 ? "" : "s"] (newest: [newest.kind]). End your turn to read them, then act on the newest order first."

/// Returns the newest queued event of the brain, or null.
/datum/ai_api_tool/borg_action/wait/proc/get_last_event(datum/ai_api_brain/brain)
	RETURN_TYPE(/datum/ai_api_event)
	return length(brain.events) ? brain.events[length(brain.events)] : null

/// Returns how long the wait lasted so far, like "7 seconds".
/datum/ai_api_tool/borg_action/wait/proc/get_waited_text(deadline, seconds)
	var/waited = round(seconds - (deadline - world.time) / (1 SECONDS))
	return "[max(waited, 0)] second[waited == 1 ? "" : "s"]"

/// Returns a sentence about the task that is still running, or that there is none.
/datum/ai_api_tool/borg_action/wait/proc/get_task_note(datum/ai_controller/ai_api_cyborg/controller)
	if(!controller?.task_kind)
		return "No task is running."
	return "Your task is still running: [controller.blackboard[BB_API_BORG_TASK_STATUS]]."

#undef AI_API_BORG_WAIT_POLL
