/// Every mission that is running, so the one timer can serve them all.
GLOBAL_LIST_EMPTY(ai_api_missions)

/**
 * One attack mission: an AI sent cyborgs after a person its laws allow it to harm.
 *
 * Each cyborg has an ordinary job (see ai_api_job.dm) that holds the rules. The mission watches the target, sends the
 * cyborgs its position while the cameras show it (ai_api_mission_feed.dm) and closes every job when it ends
 * (ai_api_mission_rules.dm).
 */
/datum/ai_api_mission
	/// The person the cyborgs go after, weakly held.
	var/datum/weakref/target
	/// The target's name as the cyborgs and the AI read it.
	var/target_label
	/// One of AI_API_MISSION_RULES.
	var/rules
	/// The brain of the AI that sent the mission, weakly held. It hears when the jobs close.
	var/datum/weakref/owner
	/// The cyborgs on the mission and what was last sent to each.
	var/list/datum/ai_api_mission_member/members = list()
	/// world.time at which the mission runs out.
	var/expires_at = 0
	/// Where a deliver mission takes the target, as the cyborgs read it. Empty for the other rules.
	var/delivery_label = ""
	/// The areas of the delivery point, if it is an area.
	var/list/area/delivery_areas = list()
	/// The thing or tile of the delivery point, weakly held. Null if it is an area.
	var/datum/weakref/delivery_point

/datum/ai_api_mission/New(mob/living/victim, mission_rules, datum/ai_api_brain/ai/sender, minutes)
	. = ..()
	target = WEAKREF(victim)
	target_label = copytext(strip_html_simple(victim.name, AI_API_SILICON_MAX_NAME_LENGTH), 1, AI_API_SILICON_MAX_NAME_LENGTH + 1)
	rules = mission_rules
	owner = WEAKREF(sender)
	expires_at = world.time + minutes MINUTES

/datum/ai_api_mission/Destroy()
	GLOB.ai_api_missions -= src
	QDEL_LIST(members)
	target = null
	owner = null
	delivery_areas = null
	delivery_point = null
	return ..()

/// Returns the target, or null if it is gone.
/datum/ai_api_mission/proc/get_target()
	var/mob/living/found = target?.resolve()
	return QDELETED(found) ? null : found

/// Returns the AI brain that sent the mission, or null if it is gone.
/datum/ai_api_mission/proc/get_owner()
	RETURN_TYPE(/datum/ai_api_brain/ai)
	var/datum/ai_api_brain/ai/found = owner?.resolve()
	return QDELETED(found) ? null : found

/// Returns the member that is this cyborg, or null.
/datum/ai_api_mission/proc/find_member(mob/living/silicon/robot/cyborg)
	for(var/datum/ai_api_mission_member/member as anything in members)
		if(member.get_cyborg() == cyborg)
			return member
	return null

/// Returns TRUE if at least one member still has an open job.
/datum/ai_api_mission/proc/has_open_member()
	for(var/datum/ai_api_mission_member/member as anything in members)
		if(member.get_job()?.is_open())
			return TRUE
	return FALSE

/// One cyborg of a mission: its job, and the last position it was sent.
/datum/ai_api_mission_member
	/// The cyborg, weakly held.
	var/datum/weakref/cyborg
	/// The cyborg's job for the mission, weakly held.
	var/datum/weakref/job
	/// world.time of the last position sent. 0 if none was sent yet.
	var/last_sent_at = 0
	/// Where the last position sent was, weakly held. Null if none was sent yet.
	var/datum/weakref/last_sent_turf
	/// The area the last position sent was in, weakly held.
	var/datum/weakref/last_sent_area

/datum/ai_api_mission_member/New(mob/living/silicon/robot/borg, datum/ai_api_job/borg_job)
	. = ..()
	cyborg = WEAKREF(borg)
	job = WEAKREF(borg_job)

/datum/ai_api_mission_member/Destroy()
	cyborg = null
	job = null
	last_sent_turf = null
	last_sent_area = null
	return ..()

/// Returns the cyborg, or null if it is gone.
/datum/ai_api_mission_member/proc/get_cyborg()
	var/mob/living/silicon/robot/found = cyborg?.resolve()
	return QDELETED(found) ? null : found

/// Returns the job, or null if it is gone.
/datum/ai_api_mission_member/proc/get_job()
	RETURN_TYPE(/datum/ai_api_job)
	var/datum/ai_api_job/found = job?.resolve()
	return QDELETED(found) ? null : found
