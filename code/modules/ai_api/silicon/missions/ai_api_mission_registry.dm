/// Id of the shared mission timer, or null while it is stopped.
GLOBAL_VAR(ai_api_mission_timer)

/// Adds the mission to the running ones and starts the timer if it is not running.
/proc/ai_api_mission_register(datum/ai_api_mission/mission)
	GLOB.ai_api_missions += mission
	if(GLOB.ai_api_mission_timer)
		return
	GLOB.ai_api_mission_timer = addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_mission_pass)), AI_API_MISSION_TICK, TIMER_LOOP | TIMER_STOPPABLE)

/// The body of the mission timer: one pass over the running missions. Stops the timer when there are none.
/proc/ai_api_mission_pass()
	for(var/datum/ai_api_mission/mission as anything in GLOB.ai_api_missions.Copy())
		mission.run_pass()
	if(length(GLOB.ai_api_missions))
		return
	deltimer(GLOB.ai_api_mission_timer)
	GLOB.ai_api_mission_timer = null

/// Returns the running mission this cyborg is on, or null. If target is given, only a mission against that person counts.
/proc/ai_api_mission_for_borg(mob/living/silicon/robot/cyborg, mob/living/target)
	for(var/datum/ai_api_mission/mission as anything in GLOB.ai_api_missions)
		if(!mission.find_member(cyborg))
			continue
		if(target && mission.get_target() != target)
			continue
		return mission
	return null

/// Returns TRUE if the cyborg has a running kill mission against the target, so it may use until=dead on them. With no target, against anybody.
/proc/ai_api_mission_borg_may_kill(mob/living/silicon/robot/cyborg, atom/target)
	for(var/datum/ai_api_mission/mission as anything in GLOB.ai_api_missions)
		if(mission.rules != AI_API_MISSION_RULE_KILL || !mission.find_member(cyborg))
			continue
		if(isnull(target) || mission.get_target() == target)
			return TRUE
	return FALSE

/// Returns how many missions this AI has running.
/proc/ai_api_mission_count_for(datum/ai_api_brain/ai/sender)
	var/count = 0
	for(var/datum/ai_api_mission/mission as anything in GLOB.ai_api_missions)
		if(mission.get_owner()?.get_primary() == sender.get_primary())
			count++
	return count

/// Returns the running mission of this AI against the person, or null.
/proc/ai_api_mission_against(datum/ai_api_brain/ai/sender, mob/living/victim)
	for(var/datum/ai_api_mission/mission as anything in GLOB.ai_api_missions)
		if(mission.get_target() == victim && mission.get_owner()?.get_primary() == sender.get_primary())
			return mission
	return null

/**
 * Called when the brain closes a job as failed. If it is a mission job the brain handed out, the whole mission is cancelled:
 * every other cyborg gets its job_closed event too.
 */
/proc/ai_api_mission_job_failed(datum/ai_api_job/job, datum/ai_api_brain/closer)
	var/datum/ai_api_brain/ai/job_owner = job.get_owner()
	var/datum/ai_api_brain/ai/closing_ai = closer
	if(!istype(job_owner) || !istype(closing_ai) || job_owner.get_primary() != closing_ai.get_primary())
		return
	for(var/datum/ai_api_mission/mission as anything in GLOB.ai_api_missions.Copy())
		for(var/datum/ai_api_mission_member/member as anything in mission.members)
			if(member.get_job() == job)
				mission.end(AI_API_JOB_FAILED, "The mission against [mission.target_label] was cancelled.", closer)
				return
