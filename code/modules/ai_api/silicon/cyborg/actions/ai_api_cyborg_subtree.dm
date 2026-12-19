/**
 * Runs the cyborg's current task and nothing else.
 *
 * Replans while a task runs (its behaviours allow it) so a stop, a lockdown, a flat battery or a timeout
 * ends the task within half a second.
 */
/datum/ai_planning_subtree/ai_api_cyborg_task

/datum/ai_planning_subtree/ai_api_cyborg_task/SelectBehaviors(datum/ai_controller/controller, delta_time)
	var/datum/ai_controller/ai_api_cyborg/borg_controller = controller
	if(!istype(borg_controller) || !borg_controller.task_kind)
		return
	var/failure = borg_controller.get_planning_failure()
	if(failure)
		borg_controller.fail_task(failure)
		return SUBTREE_RETURN_FINISH_PLANNING
	if(borg_controller.end_chase_if_done())
		return SUBTREE_RETURN_FINISH_PLANNING
	borg_controller.sync_movement_delay()
	switch(borg_controller.task_kind)
		if(AI_API_BORG_TASK_MOVE)
			queue_move(borg_controller)
		if(AI_API_BORG_TASK_FOLLOW)
			borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/follow, BB_API_BORG_FOLLOW_TARGET)
		if(AI_API_BORG_TASK_USE)
			borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/use_item, BB_API_BORG_USE_TARGET)
		if(AI_API_BORG_TASK_ENGAGE)
			borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/engage, BB_API_BORG_ENGAGE_TARGET)
		if(AI_API_BORG_TASK_FIRE_AT)
			borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/fire_at, BB_API_BORG_FIRE_TARGET)
		if(AI_API_BORG_TASK_USE_ALL)
			borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/use_all, BB_API_BORG_USE_ALL_TARGET)
		if(AI_API_BORG_TASK_PULL)
			borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/pull, BB_API_BORG_PULL_TARGET)
		if(AI_API_BORG_TASK_FLEE)
			borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/move/flee, BB_API_BORG_FLEE_TARGET)
		if(AI_API_BORG_TASK_RECHARGE)
			borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/recharge, BB_API_BORG_RECHARGE_TARGET)
		if(AI_API_BORG_TASK_WAIT)
			borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/wait, BB_API_BORG_WAIT_TARGET)
	if(!length(borg_controller.planned_behaviors))
		borg_controller.fail_task(borg_controller.get_blocked_reason(borg_controller.task_kind))
	return SUBTREE_RETURN_FINISH_PLANNING

/// Walks onto a turf, or up beside anything else.
/datum/ai_planning_subtree/ai_api_cyborg_task/proc/queue_move(datum/ai_controller/ai_api_cyborg/borg_controller)
	if(borg_controller.is_riding_tube())
		borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/ride, BB_API_BORG_MOVE_TARGET)
		return
	if(borg_controller.route_job)
		borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/route_wait, BB_API_BORG_MOVE_TARGET)
		return
	var/atom/target = borg_controller.blackboard[BB_API_BORG_MOVE_TARGET]
	if(borg_controller.needs_hops(target))
		queue_hop(borg_controller)
		return
	if(isturf(target))
		borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/move, BB_API_BORG_MOVE_TARGET)
		return
	borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/move/adjacent, BB_API_BORG_MOVE_TARGET)

/// Walks to the next hop of a move that is too long for one path, or ends the move if there is no open tile toward the target.
/datum/ai_planning_subtree/ai_api_cyborg_task/proc/queue_hop(datum/ai_controller/ai_api_cyborg/borg_controller)
	if(!borg_controller.get_current_hop())
		if(borg_controller.route_job)
			borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/route_wait, BB_API_BORG_MOVE_TARGET)
			return
		borg_controller.fail_hop()
		return
	borg_controller.queue_behavior(/datum/ai_behavior/ai_api_borg_task/move/hop, BB_API_BORG_MOVE_HOP)
