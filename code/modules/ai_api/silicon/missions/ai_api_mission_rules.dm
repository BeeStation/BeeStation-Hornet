// How a mission ends: the target is dead, held or delivered, it runs out, or the AI cancels it.

/// One pass of the mission: drops cyborgs that are gone, ends the mission if it is over, and sends the position if it is not.
/datum/ai_api_mission/proc/run_pass()
	if(!has_open_member())
		qdel(src) // Every cyborg closed its job or the AI cancelled them: whoever closed them told the others.
		return
	close_lost_members()
	if(!has_open_member())
		qdel(src)
		return
	if(world.time >= expires_at)
		end(AI_API_JOB_FAILED, "The mission against [target_label] ran out of time.")
		return
	var/mob/living/victim = get_target()
	var/list/ending = get_ending(victim)
	if(ending)
		end(ending[1], ending[2])
		return
	send_feed(victim)

/// Fails the job of every cyborg that was destroyed or deleted.
/datum/ai_api_mission/proc/close_lost_members()
	for(var/datum/ai_api_mission_member/member as anything in members)
		var/datum/ai_api_job/job = member.get_job()
		if(!job?.is_open())
			continue
		var/mob/living/silicon/robot/borg = member.get_cyborg()
		if(borg && borg.stat != DEAD)
			continue
		job.close(AI_API_JOB_FAILED, "The cyborg is gone or destroyed.", TRUE)

/// Returns list(outcome, text) if what happened to the target ends the mission, or null if it goes on. victim is null if the target is gone.
/datum/ai_api_mission/proc/get_ending(mob/living/victim)
	if(!victim)
		if(rules == AI_API_MISSION_RULE_KILL)
			return list(AI_API_JOB_COMPLETED, "[target_label] is gone for good.")
		return list(AI_API_JOB_FAILED, "[target_label] no longer exists.")
	var/dead = victim.stat == DEAD
	switch(rules)
		if(AI_API_MISSION_RULE_KILL)
			if(dead)
				return list(AI_API_JOB_COMPLETED, "[target_label] is dead.")
		if(AI_API_MISSION_RULE_STUN)
			if(dead)
				return list(AI_API_JOB_FAILED, "[target_label] died before it was held.")
			if(is_held(victim))
				return list(AI_API_JOB_COMPLETED, "[target_label] is down and held by your cyborgs.")
		if(AI_API_MISSION_RULE_DELIVER)
			if(is_at_delivery(victim))
				return list(AI_API_JOB_COMPLETED, "[target_label] is at [delivery_label].")
			if(dead)
				return list(AI_API_JOB_FAILED, "[target_label] died before it reached [delivery_label].")
	return null

/// Returns TRUE if the target is down and a cyborg of the mission stands within AI_API_MISSION_HOLD_DISTANCE of them.
/datum/ai_api_mission/proc/is_held(mob/living/victim)
	if(!ai_api_cyborg_target_is_down(victim))
		return FALSE
	for(var/datum/ai_api_mission_member/member as anything in members)
		var/mob/living/silicon/robot/borg = member.get_cyborg()
		if(borg && borg.stat != DEAD && borg.z == victim.z && get_dist(borg, victim) <= AI_API_MISSION_HOLD_DISTANCE)
			return TRUE
	return FALSE

/// Returns TRUE if the target is in the delivery area, or within AI_API_MISSION_DELIVER_DISTANCE of the delivery point.
/datum/ai_api_mission/proc/is_at_delivery(mob/living/victim)
	if(length(delivery_areas))
		return get_area(victim) in delivery_areas
	var/atom/point = delivery_point?.resolve()
	var/turf/point_turf = get_turf(point)
	var/turf/victim_turf = get_turf(victim)
	if(!point_turf || !victim_turf || point_turf.z != victim_turf.z)
		return FALSE
	return get_dist(point_turf, victim_turf) <= AI_API_MISSION_DELIVER_DISTANCE

/// Ends the mission: closes the job of every cyborg that still has one open, and so tells the cyborgs and the AI. closer is the AI's brain if it cancelled.
/datum/ai_api_mission/proc/end(outcome, text, datum/ai_api_brain/closer)
	for(var/datum/ai_api_mission_member/member as anything in members)
		var/datum/ai_api_job/job = member.get_job()
		if(!job?.is_open())
			continue
		job.close(outcome, text, isnull(closer), closer ? job.get_owner() : null)
	qdel(src)
