/**
 * Carries out one task at a time for a cyborg driven by the AI API.
 *
 * The model picks the task through the cyborg tools, the controller does it over time with ordinary
 * ai_controller behaviours, then records a short result and tells the brain. There is no autonomous
 * behaviour: with no task the controller is switched off. It also stops when the cyborg dies, is locked
 * down, runs out of charge, or a player takes it over (a client logs in).
 */
/datum/ai_controller/ai_api_cyborg
	ai_movement = /datum/ai_movement/jps/ai_api_cyborg
	max_target_distance = AI_API_BORG_MAX_TARGET_DISTANCE
	can_idle = FALSE
	planning_subtrees = list(/datum/ai_planning_subtree/ai_api_cyborg_task)
	blackboard = list(BB_API_BORG_TASK_STATUS = AI_API_BORG_IDLE_TEXT)
	/// Kind of the running task, one of AI_API_BORG_TASK_*, or null when idle.
	var/task_kind
	/// Text told to the model when the task succeeds.
	var/task_success_text
	/// World time after which the task gives up, or 0 for no limit.
	var/task_deadline = 0
	/// What happened to the last task that ended, until the brain reads it.
	var/last_result

/// Longer paths than the stock pathfinder allows, because the model may send a cyborg across the station.
/datum/ai_movement/jps/ai_api_cyborg
	maximum_length = AI_API_BORG_PATH_LENGTH

/datum/ai_controller/ai_api_cyborg/TryPossessPawn(atom/new_pawn)
	if(!istype(new_pawn, /mob/living/silicon/robot))
		return AI_CONTROLLER_INCOMPATIBLE
	return NONE

/datum/ai_controller/ai_api_cyborg/UnpossessPawn(destroy)
	forget_task() // Detaching is not a failure to report.
	return ..()

/datum/ai_controller/ai_api_cyborg/setup_able_to_run()
	. = ..()
	// Lockdown immobilises the cyborg through this trait.
	RegisterSignals(pawn, list(SIGNAL_ADDTRAIT(TRAIT_IMMOBILIZED), SIGNAL_REMOVETRAIT(TRAIT_IMMOBILIZED)), PROC_REF(update_able_to_run))

/datum/ai_controller/ai_api_cyborg/clear_able_to_run()
	. = ..()
	UnregisterSignal(pawn, list(SIGNAL_ADDTRAIT(TRAIT_IMMOBILIZED), SIGNAL_REMOVETRAIT(TRAIT_IMMOBILIZED)))

/datum/ai_controller/ai_api_cyborg/get_able_to_run()
	. = ..()
	if(. & AI_UNABLE_TO_RUN)
		return
	if(get_blocking_problem())
		return AI_UNABLE_TO_RUN

/// Running only while there is a task and nothing stops the cyborg. No idling and no wait for players on the level.
/datum/ai_controller/ai_api_cyborg/get_expected_ai_status()
	if(isnull(pawn) || isnull(get_turf(pawn)) || !task_kind || !able_to_run || on_failed_planning_timeout)
		return AI_STATUS_OFF
	return AI_STATUS_ON

/// Planning only fails when the task cannot start, and the subtree ends the task itself then. Never time out.
/datum/ai_controller/ai_api_cyborg/planning_failed()
	return

/// Returns the cyborg this controller drives, or null.
/datum/ai_controller/ai_api_cyborg/proc/get_borg()
	if(!istype(pawn, /mob/living/silicon/robot))
		return null
	return pawn

/// Returns why the cyborg cannot act now, or null if it can.
/datum/ai_controller/ai_api_cyborg/proc/get_blocking_problem()
	var/mob/living/silicon/robot/borg = get_borg()
	if(!borg)
		return "You no longer exist."
	return ai_api_cyborg_get_problem(borg)

/// Returns why the running task must end now, or null: the cyborg cannot act, or the task ran out of time.
/datum/ai_controller/ai_api_cyborg/proc/get_planning_failure()
	var/problem = get_blocking_problem()
	if(problem)
		return problem
	if(task_deadline && world.time > task_deadline)
		return "Gave up: it took too long."
	return null

/// Matches the controller's step delay to the cyborg's current speed.
/datum/ai_controller/ai_api_cyborg/proc/sync_movement_delay()
	var/mob/living/silicon/robot/borg = get_borg()
	if(borg)
		movement_delay = max(borg.cached_multiplicative_slowdown, AI_API_BORG_MIN_MOVE_DELAY)

/// Returns the blackboard key that holds the target of a kind of task.
/datum/ai_controller/ai_api_cyborg/proc/get_target_key(kind)
	switch(kind)
		if(AI_API_BORG_TASK_MOVE)
			return BB_API_BORG_MOVE_TARGET
		if(AI_API_BORG_TASK_FOLLOW)
			return BB_API_BORG_FOLLOW_TARGET
		if(AI_API_BORG_TASK_USE)
			return BB_API_BORG_USE_TARGET
	return null

/// Starts a task, replacing the running one without reporting it. Returns FALSE if the target is gone.
/// status_text is shown while it runs, success_text is the result if it succeeds, timeout_time is 0 for no limit.
/datum/ai_controller/ai_api_cyborg/proc/start_task(kind, atom/target, status_text, success_text, timeout_time)
	var/target_key = get_target_key(kind)
	if(!target_key || QDELETED(target))
		return FALSE
	forget_task()
	CancelActions()
	last_result = null
	task_kind = kind
	task_success_text = success_text
	task_deadline = timeout_time ? world.time + timeout_time : 0
	sync_movement_delay()
	set_blackboard_key(target_key, target)
	set_blackboard_key(BB_API_BORG_TASK_STATUS, status_text)
	reset_ai_status()
	return TRUE

/// Ends the running task at the model's request. Returns FALSE if there was none.
/datum/ai_controller/ai_api_cyborg/proc/stop_task()
	if(!task_kind)
		return FALSE
	var/stopped_status = blackboard[BB_API_BORG_TASK_STATUS]
	clear_task()
	last_result = "Stopped: [stopped_status]"
	return TRUE

/// Records the end of the running task of this kind, clears it and tells the brain. Does nothing if another task replaced it.
/datum/ai_controller/ai_api_cyborg/proc/finish_task(kind, result_text)
	if(!task_kind || task_kind != kind)
		return
	last_result = copytext(result_text, 1, AI_API_BORG_MAX_RESULT_LENGTH)
	clear_task()
	ai_api_cyborg_task_finished(get_borg(), last_result)

/// Called by the behaviours when they end. Turns the outcome into a result.
/datum/ai_controller/ai_api_cyborg/proc/on_behavior_finished(kind, succeeded)
	if(task_kind != kind)
		return
	if(succeeded)
		finish_task(kind, task_success_text)
		return
	finish_task(kind, get_failure_text())

/// Ends the running task as failed for a reason.
/datum/ai_controller/ai_api_cyborg/proc/fail_task(reason)
	finish_task(task_kind, "Failed: [blackboard[BB_API_BORG_TASK_STATUS]]. [reason]")

/// Returns the result text of a task that did not complete.
/datum/ai_controller/ai_api_cyborg/proc/get_failure_text()
	var/reason = get_planning_failure() || "The way is blocked or the target is gone."
	return "Failed: [blackboard[BB_API_BORG_TASK_STATUS]]. [reason]"

/// Drops the task and its targets without stopping behaviours or telling anyone.
/datum/ai_controller/ai_api_cyborg/proc/forget_task()
	task_kind = null
	task_success_text = null
	task_deadline = 0
	for(var/kind in list(AI_API_BORG_TASK_MOVE, AI_API_BORG_TASK_FOLLOW, AI_API_BORG_TASK_USE))
		clear_blackboard_key(get_target_key(kind))
	set_blackboard_key(BB_API_BORG_TASK_STATUS, AI_API_BORG_IDLE_TEXT)

/// Drops the task, stops what the cyborg is doing and switches the controller off.
/datum/ai_controller/ai_api_cyborg/proc/clear_task()
	forget_task()
	reset_ai_status()

/// Returns the current task and its status, for the model.
/datum/ai_controller/ai_api_cyborg/proc/get_task_text()
	var/text = blackboard[BB_API_BORG_TASK_STATUS] || AI_API_BORG_IDLE_TEXT
	if(last_result)
		text += " Last result: [last_result]"
	return text

/// Returns what happened to the last finished task and forgets it, or null if nothing new.
/datum/ai_controller/ai_api_cyborg/proc/take_last_result()
	. = last_result
	last_result = null

/// The stock version idles the controller, which this one never does. Go back to the normal rules instead.
/datum/ai_controller/ai_api_cyborg/on_sentience_lost()
	SIGNAL_HANDLER
	UnregisterSignal(pawn, COMSIG_MOB_LOGOUT)
	RegisterSignal(pawn, COMSIG_MOB_LOGIN, PROC_REF(on_sentience_gained))
	reset_ai_status()
