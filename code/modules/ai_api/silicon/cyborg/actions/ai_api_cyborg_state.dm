/**
 * The state of the multi-step tasks of the cyborg controller: chasing a target and working through a list.
 * Behaviours are shared between all cyborgs, so everything that changes lives here.
 */

/// Returns TRUE if the target is down: not conscious, incapacitated, restrained or handcuffed. For a thing that is not a creature, TRUE if it is destroyed.
/proc/ai_api_cyborg_target_is_down(atom/target)
	if(QDELETED(target))
		return TRUE
	if(!isliving(target))
		return FALSE
	var/mob/living/victim = target
	if(victim.stat != CONSCIOUS)
		return TRUE
	if(victim.incapacitated & (TRADITIONAL_INCAPACITATED | INCAPABLE_RESTRAINTS))
		return TRUE
	var/mob/living/carbon/carbon_victim = victim
	return istype(carbon_victim) && !isnull(carbon_victim.handcuffed)

/// Returns TRUE if the target is dead or destroyed. For a thing that is not a creature, TRUE if it is destroyed.
/proc/ai_api_cyborg_target_is_dead(atom/target)
	if(QDELETED(target))
		return TRUE
	var/mob/living/victim = target
	return istype(victim) && victim.stat == DEAD

/datum/ai_controller/ai_api_cyborg
	/// Whether the target of the running engage or fire task is a creature, as a destroyed one cannot be asked.
	var/chase_target_living = FALSE
	/// Whether the running engage or fire task goes on until the target is dead (a kill mission), not only until it is down.
	var/chase_until_dead = FALSE
	/// World time since which the chase target has been out of sight, or 0 if it is in sight.
	var/chase_lost_since = 0
	/// The things a use-on-all task still has to work through, the current one first.
	var/list/use_all_queue
	/// How many things the use-on-all task has finished.
	var/use_all_done = 0
	/// How many things the use-on-all task started with.
	var/use_all_total = 0
	/// One of AI_API_BORG_USE_ALL_*, how far the current thing of a use-on-all task is.
	var/use_all_progress = AI_API_BORG_USE_ALL_READY
	/// What the use-on-all task works on, for its result.
	var/use_all_name

/// Forgets the state of the chase and use-on-all tasks.
/datum/ai_controller/ai_api_cyborg/proc/reset_extra_task_state()
	chase_target_living = FALSE
	chase_until_dead = FALSE
	chase_lost_since = 0
	use_all_queue = null
	use_all_done = 0
	use_all_total = 0
	use_all_progress = AI_API_BORG_USE_ALL_READY
	use_all_name = null
	reset_drag_state()

/// Remembers what kind of target an engage or fire task chases. Call right after starting the task.
/datum/ai_controller/ai_api_cyborg/proc/begin_chase(atom/target, until_dead = FALSE)
	chase_target_living = isliving(target)
	chase_until_dead = until_dead
	chase_lost_since = 0

/// Ends the running engage or fire task if its target is down, destroyed or lost, or the item cannot be used. Returns TRUE if it ended it.
/datum/ai_controller/ai_api_cyborg/proc/end_chase_if_done()
	if(task_kind != AI_API_BORG_TASK_ENGAGE && task_kind != AI_API_BORG_TASK_FIRE_AT)
		return FALSE
	var/atom/target = blackboard[get_target_key(task_kind)]
	if(chase_until_dead && ai_api_cyborg_target_is_dead(target))
		finish_task(task_kind, task_success_text)
		return TRUE
	if(chase_until_dead && !ai_api_mission_borg_may_kill(get_borg(), target))
		fail_task("Your kill mission against [get_target_name()] is over, so stop. until=dead only works while the mission runs.")
		return TRUE
	if(QDELETED(target) && chase_target_living && !chase_until_dead)
		fail_task("[get_target_name()] is gone. Use cyborg_look to see what is around you now.")
		return TRUE
	if(!chase_until_dead && ai_api_cyborg_target_is_down(target))
		finish_task(task_kind, task_success_text)
		return TRUE
	var/item_problem = get_chase_item_problem()
	if(item_problem)
		fail_task(item_problem)
		return TRUE
	return end_chase_if_lost(target)

/// Returns why the active item cannot be used for the running chase, or null.
/datum/ai_controller/ai_api_cyborg/proc/get_chase_item_problem()
	var/mob/living/silicon/robot/borg = get_borg()
	var/obj/item/active_item = borg?.get_active_held_item()
	if(!active_item)
		return "You have no active item any more. Equip one with cyborg_select_tool."
	if(task_kind != AI_API_BORG_TASK_FIRE_AT)
		return null
	var/obj/item/gun/gun = active_item
	if(!istype(gun) || !gun.can_shoot())
		return "Your weapon cannot fire any more (out of charge, ammo or broken). Equip another with cyborg_select_tool, or use cyborg_engage."
	return null

/// Tracks how long the target has been out of sight and fails the task once it is too long. Returns TRUE if it ended the task.
/datum/ai_controller/ai_api_cyborg/proc/end_chase_if_lost(atom/target)
	var/mob/living/silicon/robot/borg = get_borg()
	if(target in view(AI_API_BORG_VIEW_RANGE, borg))
		chase_lost_since = 0
		return FALSE
	if(!chase_lost_since)
		chase_lost_since = world.time
		return FALSE
	if(world.time - chase_lost_since < AI_API_BORG_CHASE_LOST_GRACE)
		return FALSE
	var/seconds_lost = round(AI_API_BORG_CHASE_LOST_GRACE / (1 SECONDS))
	var/mission_hint = ai_api_mission_for_borg(borg) ? " Your AI's mission feed sends their position when the cameras see them: go there with cyborg_move_to and engage again." : ""
	fail_task("Lost sight of [get_target_name()] for [seconds_lost] seconds. Use cyborg_search to find them, or cyborg_follow.[mission_hint]")
	return TRUE

/// Starts the queue of a use-on-all task. The first thing must already be the task's target.
/datum/ai_controller/ai_api_cyborg/proc/begin_use_all(list/targets, name)
	use_all_queue = targets.Copy()
	use_all_total = length(targets)
	use_all_done = 0
	use_all_progress = AI_API_BORG_USE_ALL_READY
	use_all_name = name

/// Clicks the current thing of a use-on-all task with the active item. Sleeps if the item does, so call it asynchronously.
/datum/ai_controller/ai_api_cyborg/proc/use_all_interact(atom/target)
	use_all_progress = AI_API_BORG_USE_ALL_ACTING
	ai_interact(target)
	if(task_kind == AI_API_BORG_TASK_USE_ALL && blackboard[BB_API_BORG_USE_ALL_TARGET] == target)
		use_all_progress = AI_API_BORG_USE_ALL_ACTED

/// Called when the behaviour on one thing of a use-on-all task ended. Moves on to the next thing, or ends the task.
/datum/ai_controller/ai_api_cyborg/proc/use_all_step_finished(succeeded)
	if(task_kind != AI_API_BORG_TASK_USE_ALL || !length(use_all_queue))
		return
	if(succeeded && use_all_progress == AI_API_BORG_USE_ALL_ACTED)
		use_all_done++
	use_all_progress = AI_API_BORG_USE_ALL_READY
	use_all_queue.Cut(1, 2)
	while(length(use_all_queue))
		var/atom/queued = use_all_queue[1]
		if(!QDELETED(queued))
			break
		use_all_queue.Cut(1, 2)
	if(!length(use_all_queue))
		finish_task(AI_API_BORG_TASK_USE_ALL, "Used it on [use_all_done] of [use_all_total] [use_all_name].")
		return
	set_blackboard_key(BB_API_BORG_USE_ALL_TARGET, use_all_queue[1])
