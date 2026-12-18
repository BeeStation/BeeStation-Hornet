/**
 * Keeps a person down: stays by them and stuns, flashes or sedates them again just before it wears off. With a
 * destination it grabs them and drags them there through the cyborg's ordinary drag, stunning on the way, then holds
 * them. It runs in the background and tells the brain when it ends.
 */
/// Absolute var path so the robot file does not need editing. The cyborg's running keep-down job, if any.
/mob/living/silicon/robot/var/datum/ai_api_cyborg_keepdown_job/ai_api_keepdown_job

/datum/ai_api_cyborg_keepdown_job
	/// The cyborg that keeps the person down.
	var/mob/living/silicon/robot/borg
	/// The person kept down.
	var/mob/living/victim
	/// AI_API_BORG_KEEPDOWN_AUTO, _STUN or _SEDATE.
	var/method
	/// Where the person is taken, or null to keep them where they are.
	var/atom/destination
	/// Name of the destination, for texts.
	var/destination_label
	/// Set to end the job at the next look.
	var/cancelled = FALSE
	/// World time the job gives up.
	var/deadline = 0
	/// TRUE once the drag to the destination was started.
	var/drag_started = FALSE
	/// TRUE once the person lies on the destination tile.
	var/delivered = FALSE
	/// World time of the last stun or injection.
	var/last_applied = 0
	/// How many times the person was stunned or injected.
	var/applications = 0
	/// Applications in a row that did nothing.
	var/failures = 0
	/// Why no tool could be chosen the last time, or null.
	var/tool_problem

/datum/ai_api_cyborg_keepdown_job/New(mob/living/silicon/robot/new_borg, mob/living/new_victim, new_method, atom/new_destination, new_label)
	borg = new_borg
	victim = new_victim
	method = new_method
	destination = new_destination
	destination_label = new_label
	deadline = world.time + AI_API_BORG_KEEPDOWN_TIMEOUT

/datum/ai_api_cyborg_keepdown_job/Destroy()
	if(borg?.ai_api_keepdown_job == src)
		borg.ai_api_keepdown_job = null
	borg = null
	victim = null
	destination = null
	return ..()

/// Runs the job until something ends it. Call asynchronously.
/datum/ai_api_cyborg_keepdown_job/proc/start_work()
	set waitfor = FALSE
	var/end_reason
	while(!end_reason)
		end_reason = get_end_reason() || work_once()
		sleep(AI_API_BORG_KEEPDOWN_TICK)
	finish(end_reason)

/// Reports the end to the brain and drops the job.
/datum/ai_api_cyborg_keepdown_job/proc/finish(end_reason)
	var/mob/living/silicon/robot/builder = borg
	var/victim_name = victim ? strip_html_simple(victim.name, AI_API_BORG_MAX_QUERY_LENGTH) : "the target"
	ai_api_cyborg_task_finished(builder, "Stopped keeping [victim_name] down: [end_reason] You acted [applications] time\s.")
	qdel(src)

/// Returns why the job must end now, or null.
/datum/ai_api_cyborg_keepdown_job/proc/get_end_reason()
	if(QDELETED(borg))
		return "the cyborg is gone."
	var/problem = ai_api_cyborg_get_problem(borg)
	if(problem)
		return problem
	if(cancelled)
		return "cancelled."
	if(world.time > deadline)
		return "the time was up."
	if(borg.cell.percent() < AI_API_BORG_KEEPDOWN_MIN_CHARGE)
		return "your charge is low; recharge with cyborg_recharge."
	return get_victim_end_reason() || get_task_end_reason()

/// Returns why the job must end because of the person, or null.
/datum/ai_api_cyborg_keepdown_job/proc/get_victim_end_reason()
	if(QDELETED(victim) || !isturf(victim.loc) || victim.z != borg.z)
		return "they are gone."
	if(victim.stat == DEAD)
		return "they are dead."
	if(HAS_TRAIT(victim, TRAIT_CRITICAL_CONDITION))
		return "they are in critical condition and stay down by themselves; do not hit them. Heal or carry them."
	if(victim.pulledby && victim.pulledby != borg && get_dist(borg, victim) > 1)
		return "someone else pulled them away."
	if(!destination && get_dist(borg, victim) > AI_API_BORG_KEEPDOWN_LOST_RANGE)
		return "you lost them."
	return null

/// Returns why the job must end because the cyborg was given other work, or null. Walking and pulling tasks are fine.
/datum/ai_api_cyborg_keepdown_job/proc/get_task_end_reason()
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(borg)
	if(!controller)
		return "your task controller is gone."
	var/static/list/allowed_tasks = list(AI_API_BORG_TASK_MOVE, AI_API_BORG_TASK_PULL, AI_API_BORG_TASK_FOLLOW)
	if(controller.task_kind && !(controller.task_kind in allowed_tasks))
		return "you were given another task."
	return null

/// One step of the work: get next to the person or on the way, then stun them if they need it. Returns an end reason, or null.
/datum/ai_api_cyborg_keepdown_job/proc/work_once()
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(borg)
	var/problem = manage_movement(controller)
	if(problem)
		return problem
	return apply_if_needed()

/// Starts the drag, or closes in on the person. Returns an end reason, or null.
/datum/ai_api_cyborg_keepdown_job/proc/manage_movement(datum/ai_controller/ai_api_cyborg/controller)
	if(destination && !drag_started)
		drag_started = TRUE
		if(!controller.start_task(AI_API_BORG_TASK_PULL, victim, "Taking [victim.name] to [destination_label]", "You hold [victim.name].", AI_API_BORG_PULL_TIMEOUT))
			return "the drag could not start."
		controller.begin_drag(destination, destination_label, strip_html_simple(victim.name, AI_API_BORG_MAX_QUERY_LENGTH))
		return null
	if(controller.task_kind == AI_API_BORG_TASK_FOLLOW && !destination && get_dist(borg, victim) <= AI_API_BORG_KEEPDOWN_NEAR)
		controller.stop_task()
	if(controller.task_kind)
		return null
	if(drag_started && !delivered)
		var/turf/spot = get_turf(destination)
		if(borg.loc != spot && victim.loc != spot)
			return "the drag stopped before it reached [destination_label]."
		var/problem = push_victim()
		if(problem)
			return problem
		delivered = TRUE
		return null
	close_in(controller)
	return null

/// Walks up beside the person: by following from afar, by stepping when near.
/datum/ai_api_cyborg_keepdown_job/proc/close_in(datum/ai_controller/ai_api_cyborg/controller)
	var/distance = get_dist(borg, victim)
	if(distance <= 1)
		return
	if(distance > AI_API_BORG_KEEPDOWN_NEAR)
		controller.start_task(AI_API_BORG_TASK_FOLLOW, victim, "Closing in on [victim.name] to keep them down", "You are by them.", 0)
		return
	step_to(borg, victim, 1)

/**
 * Puts the pulled person on the destination tile: the cyborg, standing on it, steps on in a straight line away from
 * the person, so the pull drags them onto the tile. Then it lets go. Returns an end reason, or null on success.
 */
/datum/ai_api_cyborg_keepdown_job/proc/push_victim()
	var/turf/spot = get_turf(destination)
	if(victim.loc != spot)
		if(get_dist(victim, spot) != 1)
			return "you lost your grip on them before the destination."
		if(borg.pulling != victim)
			borg.start_pulling(victim)
		step_beyond(spot, get_turf(victim))
	if(victim.loc != spot)
		return "you could not put them on [destination_label]: there is no free tile to step onto beyond it."
	borg.stop_pulling()
	return null

/// Steps the cyborg from the destination tile to a free tile that is not beside the person, ahead of them first.
/datum/ai_api_cyborg_keepdown_job/proc/step_beyond(turf/spot, turf/behind)
	var/list/options = list(locate(spot.x * 2 - behind.x, spot.y * 2 - behind.y, spot.z))
	for(var/direction in GLOB.cardinals)
		options += get_step(spot, direction)
	for(var/turf/option in options)
		if(!option || get_dist(option, behind) < 2 || !ai_api_cyborg_combat_walkable(option) || isspaceturf(option) || (locate(/mob/living) in option))
			continue
		step_to(borg, option, 0)
		sleep(max(borg.cached_multiplicative_slowdown, 1))
		if(borg.loc == option)
			return
