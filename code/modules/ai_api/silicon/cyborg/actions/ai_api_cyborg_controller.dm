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
	/// World time the running task started.
	var/task_started = 0
	/// Says which running task the newest start_task replaced, until the starting tool reads it.
	var/replaced_note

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
		return "Gave up: it took too long. Try again, break the job into shorter steps, or pick something nearer."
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
		if(AI_API_BORG_TASK_ENGAGE)
			return BB_API_BORG_ENGAGE_TARGET
		if(AI_API_BORG_TASK_FIRE_AT)
			return BB_API_BORG_FIRE_TARGET
		if(AI_API_BORG_TASK_USE_ALL)
			return BB_API_BORG_USE_ALL_TARGET
		if(AI_API_BORG_TASK_PULL)
			return BB_API_BORG_PULL_TARGET
		if(AI_API_BORG_TASK_FLEE)
			return BB_API_BORG_FLEE_TARGET
		if(AI_API_BORG_TASK_RECHARGE)
			return BB_API_BORG_RECHARGE_TARGET
		if(AI_API_BORG_TASK_WAIT)
			return BB_API_BORG_WAIT_TARGET
	return null

/// Starts a task, replacing the running one without reporting it. Returns FALSE if the target is gone.
/// status_text is shown while it runs, success_text is the result if it succeeds, timeout_time is 0 for no limit.
/datum/ai_controller/ai_api_cyborg/proc/start_task(kind, atom/target, status_text, success_text, timeout_time)
	var/target_key = get_target_key(kind)
	if(!target_key || QDELETED(target))
		return FALSE
	replaced_note = task_kind ? "Replaced the running task: [blackboard[BB_API_BORG_TASK_STATUS]] (you were at [ai_api_coord_text(pawn)])." : null
	forget_task()
	CancelActions()
	last_result = null
	task_started = world.time
	task_kind = kind
	task_success_text = success_text
	task_deadline = timeout_time ? world.time + timeout_time : 0
	sync_movement_delay()
	set_blackboard_key(target_key, target)
	set_blackboard_key(BB_API_BORG_TASK_STATUS, status_text)
	reset_ai_status()
	return TRUE

/// Returns the note about the task the last start_task replaced, or an empty text, and forgets it. Tools add it to their result.
/datum/ai_controller/ai_api_cyborg/proc/take_replaced_note()
	. = replaced_note || ""
	replaced_note = null

/// Ends the running task at the model's request. Returns FALSE if there was none.
/datum/ai_controller/ai_api_cyborg/proc/stop_task()
	if(!task_kind)
		return FALSE
	var/stopped_status = blackboard[BB_API_BORG_TASK_STATUS]
	clear_task()
	last_result = "Stopped: [stopped_status] [get_position_note()]"
	return TRUE

/// Records the end of the running task of this kind, clears it and tells the brain. Does nothing if another task replaced it.
/datum/ai_controller/ai_api_cyborg/proc/finish_task(kind, result_text)
	if(!task_kind || task_kind != kind)
		return
	last_result = copytext("[result_text][get_pull_note(kind)]", 1, AI_API_BORG_MAX_RESULT_LENGTH)
	clear_task()
	ai_api_cyborg_task_finished(get_borg(), "[last_result] [get_position_note()]")

/// Returns where the cyborg is as a sentence the model can quote, like "You are at (112,98) in Medbay."
/datum/ai_controller/ai_api_cyborg/proc/get_position_note()
	var/turf/place = get_turf(pawn)
	if(!place)
		return ""
	return "You are at [ai_api_coord_text(place)] in [strip_html_simple(get_area_name(place, TRUE), AI_API_BORG_MAX_QUERY_LENGTH)]."

/// Returns how long the running task has run, like "12s".
/datum/ai_controller/ai_api_cyborg/proc/get_task_elapsed_text()
	return "[round((world.time - task_started) / (1 SECONDS))]s"

/// Returns the target of the running task with its position, like "Captain (112,98)", or null if it has none worth naming.
/datum/ai_controller/ai_api_cyborg/proc/get_target_position_text()
	var/target_key = get_target_key(task_kind)
	var/atom/target = target_key ? blackboard[target_key] : null
	var/turf/place = QDELETED(target) ? null : get_turf(target)
	if(!place)
		return null
	return "[isturf(target) ? "tile" : get_target_name()] [ai_api_coord_text(place)]"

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

/// Returns the result text of a task that did not complete: what failed, why, and what to do next.
/datum/ai_controller/ai_api_cyborg/proc/get_failure_text()
	var/reason = get_planning_failure() || get_blocked_reason(task_kind)
	return "Failed: [blackboard[BB_API_BORG_TASK_STATUS]]. [reason]"

/// Returns the name of the target of the running task for results, or a generic word if it has none that is worth naming.
/datum/ai_controller/ai_api_cyborg/proc/get_target_name()
	var/target_key = get_target_key(task_kind)
	var/atom/target = target_key ? blackboard[target_key] : null
	if(QDELETED(target) || isturf(target))
		return "the target"
	return strip_html_simple(target.name, AI_API_BORG_MAX_QUERY_LENGTH)

/// Returns why a task of this kind most likely failed without a stated reason, and what the model can do about it.
/datum/ai_controller/ai_api_cyborg/proc/get_blocked_reason(kind)
	var/target_name = get_target_name()
	switch(kind)
		if(AI_API_BORG_TASK_MOVE)
			return "The way is blocked: no path to there. [get_move_blockage_text()]Plan it with cyborg_route, try another destination, or open the door in the way with cyborg_door_control."
		if(AI_API_BORG_TASK_FOLLOW)
			return "Lost [target_name]: they are gone or out of reach. Use cyborg_search to find them, then cyborg_follow."
		if(AI_API_BORG_TASK_USE, AI_API_BORG_TASK_USE_ALL)
			return "Could not reach [target_name] or use the item on it. Check it with cyborg_look, open doors in the way with cyborg_door_control, or pick another target."
		if(AI_API_BORG_TASK_ENGAGE, AI_API_BORG_TASK_FIRE_AT)
			return "Could not get to [target_name]. Find them with cyborg_search, then try again, or call for help."
		if(AI_API_BORG_TASK_PULL)
			return "Could not reach [target_name] to pull it. Check it with cyborg_look, or open the way with cyborg_door_control."
		if(AI_API_BORG_TASK_FLEE)
			return "Could not get away: the route is blocked. Try cyborg_move_to a different area, or open a door with cyborg_door_control."
		if(AI_API_BORG_TASK_RECHARGE)
			return "Could not reach the recharging station: the way is blocked or it was taken. Try cyborg_recharge again, or open doors with cyborg_door_control."
		if(AI_API_BORG_TASK_WAIT)
			return "Could not stay in place: you were moved and could not walk back. Use cyborg_wait again."
	return "The way is blocked or the target is gone. Look around with cyborg_look and choose a new task."

/// Drops the task and its targets without stopping behaviours or telling anyone.
/datum/ai_controller/ai_api_cyborg/proc/forget_task()
	task_kind = null
	task_success_text = null
	task_deadline = 0
	for(var/kind in AI_API_BORG_ALL_TASK_KINDS)
		clear_blackboard_key(get_target_key(kind))
	clear_blackboard_key(BB_API_BORG_WAIT_UNTIL)
	reset_extra_task_state()
	reset_move_state()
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
