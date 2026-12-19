/**
 * Chases the target and keeps hitting it with the active item, in combat mode.
 *
 * It never ends itself: the subtree ends the task when the target is down, destroyed or lost. It goes through
 * the cyborg's own ClickOn, so the click cooldown and every check of the item apply.
 */
/datum/ai_behavior/ai_api_borg_task/engage
	required_distance = 1
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	task_kind = AI_API_BORG_TASK_ENGAGE

/datum/ai_behavior/ai_api_borg_task/engage/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/atom/target = controller.blackboard[target_key]
	var/mob/living/silicon/robot/borg = controller.pawn
	if(QDELETED(target) || !istype(borg) || !borg.get_active_held_item())
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	if(borg.next_move > world.time)
		return AI_BEHAVIOR_DELAY
	INVOKE_ASYNC(controller, TYPE_PROC_REF(/datum/ai_controller, ai_interact), target, TRUE)
	return AI_BEHAVIOR_DELAY

/**
 * Shoots the target with the active gun from a distance, moving to keep a clear line.
 *
 * Like engage it never ends itself. It keeps closing in while it is far away or has no clear line.
 */
/datum/ai_behavior/ai_api_borg_task/fire_at
	required_distance = AI_API_BORG_FIRE_DISTANCE
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_MOVE_AND_PERFORM | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	action_cooldown = CLICK_CD_RANGE
	task_kind = AI_API_BORG_TASK_FIRE_AT

/datum/ai_behavior/ai_api_borg_task/fire_at/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/atom/target = controller.blackboard[target_key]
	var/mob/living/silicon/robot/borg = controller.pawn
	if(QDELETED(target) || !istype(borg) || !istype(borg.get_active_held_item(), /obj/item/gun))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	if(get_dist(borg, target) > AI_API_BORG_FIRE_DISTANCE)
		return AI_BEHAVIOR_DELAY // The controller is still walking closer.
	if(!can_see(borg, target, AI_API_BORG_FIRE_DISTANCE))
		step_to(borg, target, 1) // Something is in the way: get around it.
		return AI_BEHAVIOR_DELAY
	if(borg.next_move > world.time)
		return AI_BEHAVIOR_DELAY
	INVOKE_ASYNC(controller, TYPE_PROC_REF(/datum/ai_controller, ai_interact), target, TRUE)
	return AI_BEHAVIOR_DELAY
