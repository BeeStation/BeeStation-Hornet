/**
 * Base of the cyborg task behaviours. Walks to the target in a blackboard key, and tells the controller how it ended.
 * Not used itself, only its subtypes.
 */
/datum/ai_behavior/ai_api_borg_task
	required_distance = 0
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	/// The AI_API_BORG_TASK_* kind this behaviour carries out.
	var/task_kind

/datum/ai_behavior/ai_api_borg_task/setup(datum/ai_controller/controller, target_key)
	. = ..()
	var/atom/target = controller.blackboard[target_key]
	if(QDELETED(target))
		return FALSE
	set_movement_target(controller, target)

/datum/ai_behavior/ai_api_borg_task/finish_action(datum/ai_controller/controller, succeeded, target_key)
	. = ..()
	var/datum/ai_controller/ai_api_cyborg/borg_controller = controller
	if(istype(borg_controller))
		report_finished(borg_controller, succeeded)

/// Tells the controller how the behaviour ended. Subtypes that work through several steps override this.
/datum/ai_behavior/ai_api_borg_task/proc/report_finished(datum/ai_controller/ai_api_cyborg/borg_controller, succeeded)
	borg_controller.on_behavior_finished(task_kind, succeeded)

/// Walks onto the target tile.
/datum/ai_behavior/ai_api_borg_task/move
	task_kind = AI_API_BORG_TASK_MOVE

/datum/ai_behavior/ai_api_borg_task/move/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/// Walks to the current hop of a move that is too long for one path. Reaching it or failing it is the controller's business, not the end of the move.
/datum/ai_behavior/ai_api_borg_task/move/hop

/datum/ai_behavior/ai_api_borg_task/move/hop/report_finished(datum/ai_controller/ai_api_cyborg/borg_controller, succeeded)
	borg_controller.hop_finished(succeeded)

/// Walks up beside the target, for something that cannot be stood on.
/datum/ai_behavior/ai_api_borg_task/move/adjacent
	required_distance = 1

/// Keeps near a mob until told to stop.
/datum/ai_behavior/ai_api_borg_task/follow
	required_distance = AI_API_BORG_FOLLOW_DISTANCE
	task_kind = AI_API_BORG_TASK_FOLLOW

/datum/ai_behavior/ai_api_borg_task/follow/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/atom/target = controller.blackboard[target_key]
	if(QDELETED(target))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	return AI_BEHAVIOR_DELAY

/**
 * Walks up to the target, then clicks it with the active module item.
 *
 * It goes through the cyborg's own ClickOn, the path a player cyborg uses, so everything the item and the
 * target check on a click still applies. The click runs asynchronously because tools can sleep in a do_after.
 */
/datum/ai_behavior/ai_api_borg_task/use_item
	required_distance = 1
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	task_kind = AI_API_BORG_TASK_USE

/datum/ai_behavior/ai_api_borg_task/use_item/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/atom/target = controller.blackboard[target_key]
	var/mob/living/silicon/robot/borg = controller.pawn
	if(QDELETED(target) || !istype(borg) || !borg.get_active_held_item())
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	INVOKE_ASYNC(controller, TYPE_PROC_REF(/datum/ai_controller, ai_interact), target)
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
