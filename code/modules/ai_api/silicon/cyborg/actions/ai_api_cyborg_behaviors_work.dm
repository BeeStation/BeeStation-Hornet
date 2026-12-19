/**
 * Works through a list of things one by one: walks up to the current one and clicks it with the active item once.
 *
 * The click runs asynchronously because the item may sleep in a do_after. The controller keeps the list and
 * the progress, and the task ends when the list is empty.
 */
/datum/ai_behavior/ai_api_borg_task/use_all
	required_distance = 1
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	task_kind = AI_API_BORG_TASK_USE_ALL

/datum/ai_behavior/ai_api_borg_task/use_all/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/datum/ai_controller/ai_api_cyborg/borg_controller = controller
	var/atom/target = controller.blackboard[target_key]
	var/mob/living/silicon/robot/borg = controller.pawn
	if(QDELETED(target) || !istype(borg) || !borg.get_active_held_item())
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	switch(borg_controller.use_all_progress)
		if(AI_API_BORG_USE_ALL_ACTING)
			return AI_BEHAVIOR_DELAY
		if(AI_API_BORG_USE_ALL_ACTED)
			return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	borg_controller.use_all_progress = AI_API_BORG_USE_ALL_ACTING
	INVOKE_ASYNC(borg_controller, TYPE_PROC_REF(/datum/ai_controller/ai_api_cyborg, use_all_interact), target)
	return AI_BEHAVIOR_DELAY

/datum/ai_behavior/ai_api_borg_task/use_all/report_finished(datum/ai_controller/ai_api_cyborg/borg_controller, succeeded)
	borg_controller.use_all_step_finished(succeeded)

/// Walks up to the target and grabs it, the way the pull key does. Pulling goes on after the task, so moving drags it along.
/datum/ai_behavior/ai_api_borg_task/pull
	required_distance = 1
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	task_kind = AI_API_BORG_TASK_PULL

/datum/ai_behavior/ai_api_borg_task/pull/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/atom/movable/target = controller.blackboard[target_key]
	var/mob/living/silicon/robot/borg = controller.pawn
	if(QDELETED(target) || !istype(borg))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	borg.start_pulling(target)
	if(borg.pulling != target)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/// A pull that is the first half of a drag goes on to walk the person away, instead of ending the task.
/datum/ai_behavior/ai_api_borg_task/pull/report_finished(datum/ai_controller/ai_api_cyborg/borg_controller, succeeded)
	if(succeeded && borg_controller.continue_drag())
		return
	return ..()

/// Runs to a tile away from a threat. Walks like a move, but is its own task so the model sees what it is doing.
/datum/ai_behavior/ai_api_borg_task/move/flee
	task_kind = AI_API_BORG_TASK_FLEE

/// Walks onto a recharging station tile and shuts it, the way a player gets in by clicking it while standing on it.
/datum/ai_behavior/ai_api_borg_task/recharge
	required_distance = 0
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	task_kind = AI_API_BORG_TASK_RECHARGE

/datum/ai_behavior/ai_api_borg_task/recharge/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/obj/machinery/recharge_station/station = controller.blackboard[target_key]
	var/mob/living/silicon/robot/borg = controller.pawn
	if(QDELETED(station) || !istype(borg) || !station.is_operational || !station.state_open || station.occupant)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	station.close_machine(borg)
	if(borg.loc != station)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/// Stays on the tile it was told to wait on until the time is up, walking back if pushed away.
/datum/ai_behavior/ai_api_borg_task/wait
	required_distance = 0
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	task_kind = AI_API_BORG_TASK_WAIT

/datum/ai_behavior/ai_api_borg_task/wait/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	if(world.time < controller.blackboard[BB_API_BORG_WAIT_UNTIL])
		return AI_BEHAVIOR_DELAY
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
