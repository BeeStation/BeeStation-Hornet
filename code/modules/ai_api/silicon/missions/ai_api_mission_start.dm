// assign_job with a mission block: the planner sends cyborgs after a person.

/datum/ai_api_tool/job/assign
	/// The type of mission this tool starts. Tests replace it with one whose camera view they decide.
	var/mission_type = /datum/ai_api_mission

/// Returns the schema of the mission block of assign_job.
/datum/ai_api_tool/job/assign/proc/make_mission_schema()
	return list("type" = "object", "description" = "Planner only: send cyborgs after a person.", "properties" = list(
		"target" = text_property("The person: name or #handle.", AI_API_JOB_MAX_TARGET),
		"cyborgs" = list("type" = "array", "description" = "More cyborgs; the cyborg argument is the first.", "maxItems" = AI_API_MISSION_MAX_CYBORGS, "items" = text_property("A cyborg's name.", AI_API_JOB_MAX_TARGET)),
		"rules" = choice_property("stun: subdue and hold. deliver: drag to deliver_to. kill: kill.", AI_API_MISSION_RULES),
		"deliver_to" = text_property("deliver: a #handle, \"x,y\" or an area.", AI_API_MISSION_MAX_DELIVERY_LENGTH),
		"expires_minutes" = number_property("Minutes before it ends.", AI_API_MISSION_MIN_MINUTES, AI_API_MISSION_MAX_MINUTES),
	), "required" = list("target", "rules"))

/// Starts the mission the input describes. Returns the tool result.
/datum/ai_api_tool/job/assign/proc/start_mission(datum/ai_api_brain/ai/ai_brain, list/input)
	var/list/block = input["mission"]
	if(!islist(block))
		return error("mission must be an object with target, rules, and for deliver a deliver_to. Optional: cyborgs, expires_minutes.")
	var/rules = get_choice_arg(block, "rules", AI_API_MISSION_RULES)
	if(!rules)
		return error("Mission not started: rules must be one of [english_list(AI_API_MISSION_RULES)], not [echo_text(block["rules"])].")
	var/minutes = AI_API_MISSION_DEFAULT_MINUTES
	if(!isnull(block["expires_minutes"]))
		minutes = get_number_arg(block, "expires_minutes", AI_API_MISSION_MIN_MINUTES, AI_API_MISSION_MAX_MINUTES)
		if(isnull(minutes))
			return error("Mission not started: [describe_number_arg_problem(block, "expires_minutes", AI_API_MISSION_MIN_MINUTES, AI_API_MISSION_MAX_MINUTES)]")
	var/mob/living/victim = find_mission_target(ai_brain, block)
	if(istext(victim))
		return error(victim)
	var/list/cyborgs = find_mission_cyborgs(ai_brain, input, block)
	if(istext(cyborgs))
		return error(cyborgs)
	var/datum/ai_api_mission/mission = new mission_type(victim, rules, ai_brain, minutes)
	var/delivery_problem = rules == AI_API_MISSION_RULE_DELIVER ? set_mission_delivery(mission, ai_brain, block) : null
	if(delivery_problem)
		qdel(mission)
		return error(delivery_problem)
	var/list/refusals = list()
	var/list/takers = list()
	for(var/mob/living/silicon/robot/cyborg as anything in cyborgs)
		var/refusal = ai_api_mission_refusal(cyborg, ai_brain.pawn, victim)
		if(!refusal)
			takers += cyborg
			continue
		refusals += "[cyborg.real_name]: [refusal]"
		ai_api_binary_send(cyborg, refusal, list())
	if(!length(takers))
		qdel(mission)
		return error("[AI_API_MISSION_NO_CYBORGS_TEXT] [refusals.Join(" ")]")
	enroll_mission_cyborgs(mission, ai_brain, takers, get_text_arg(input, "goal", AI_API_JOB_MAX_TEXT))
	ai_api_mission_register(mission)
	var/list/names = list()
	for(var/mob/living/silicon/robot/cyborg as anything in takers)
		names += cyborg.real_name
	ai_api_binary_send(ai_brain.pawn, "[english_list(names)]: mission against [mission.target_label].", list())
	return success("Mission started against [mission.target_label] ([rules]) with [english_list(names)], for [minutes] min. They get their orders and [mission.target_label]'s position whenever the cameras show them. It ends when the target is [get_mission_end_text(mission)], at expiry, or if you job fail one of the cyborgs' jobs.[length(refusals) ? " Refused: [refusals.Join(" ")]" : ""]")

/// Returns the person the mission is against, or error text.
/datum/ai_api_tool/job/assign/proc/find_mission_target(datum/ai_api_brain/ai/ai_brain, list/block)
	var/query = get_text_arg(block, "target", AI_API_JOB_MAX_TARGET)
	if(!query)
		return "Mission not started: [describe_text_arg_problem(block, "target", AI_API_JOB_MAX_TARGET)] Give the person's name or #handle."
	var/mob/living/silicon/ai/ai = ai_brain.pawn
	var/found = ai_api_job_find_person(src, ai_brain, query)
	if(istext(found))
		return found
	var/mob/living/victim = found
	if(victim in ai.connected_robots)
		return "[echo_text(query)] is your own cyborg. Pick a person to go after."
	if(victim.stat == DEAD)
		return "[echo_text(query)] is already dead."
	if(ai_api_mission_against(ai_brain, victim))
		return "You already have a mission against [echo_text(query)]. Cancel it with job fail on a cyborg's job first."
	if(ai_api_mission_count_for(ai_brain) >= AI_API_MISSION_MAX_ACTIVE)
		return "You already have [AI_API_MISSION_MAX_ACTIVE] missions running. Cancel one with job fail first."
	return victim

/// Returns the cyborgs of the mission (the cyborg argument first, then mission.cyborgs), or error text.
/datum/ai_api_tool/job/assign/proc/find_mission_cyborgs(datum/ai_api_brain/ai/ai_brain, list/input, list/block)
	var/list/names = list()
	if(!isnull(input["cyborg"]))
		names += input["cyborg"]
	if(islist(block["cyborgs"]))
		names += block["cyborgs"]
	if(!length(names))
		return "Mission not started: name at least one cyborg, in the cyborg argument or in mission.cyborgs. Use cyborg_list."
	var/list/cyborgs = list()
	for(var/name in names)
		var/found = find_cyborg(ai_brain, list("cyborg" = name))
		if(istext(found))
			return found
		var/mob/living/silicon/robot/cyborg = found
		if(!cyborg.ai_api_brain)
			return "[cyborg.real_name] is player-controlled or has no brain, so it cannot take a mission."
		if(cyborg.ai_api_brain.get_jobs().is_full())
			return "[cyborg.real_name] already has [AI_API_JOB_MAX_OPEN] open jobs. Pick another cyborg."
		cyborgs |= cyborg
	if(length(cyborgs) > AI_API_MISSION_MAX_CYBORGS)
		return "A mission takes at most [AI_API_MISSION_MAX_CYBORGS] cyborgs, not [length(cyborgs)]."
	return cyborgs

/// Sets the delivery point of a deliver mission. Returns null, or the reason it cannot be used.
/datum/ai_api_tool/job/assign/proc/set_mission_delivery(datum/ai_api_mission/mission, datum/ai_api_brain/ai/ai_brain, list/block)
	var/query = get_text_arg(block, "deliver_to", AI_API_MISSION_MAX_DELIVERY_LENGTH)
	if(!query)
		return "Mission not started: [describe_text_arg_problem(block, "deliver_to", AI_API_MISSION_MAX_DELIVERY_LENGTH)] A deliver mission needs deliver_to: a #handle, \"x,y\" or an area name."
	var/problem = mission.set_delivery(src, ai_brain, query)
	return problem ? "Mission not started: [problem]" : null

/// Returns what ends the mission, in words, for the AI's answer.
/datum/ai_api_tool/job/assign/proc/get_mission_end_text(datum/ai_api_mission/mission)
	switch(mission.rules)
		if(AI_API_MISSION_RULE_KILL)
			return "dead"
		if(AI_API_MISSION_RULE_DELIVER)
			return "at [mission.delivery_label]"
	return "down and held"

/// Opens a job on each cyborg's list, tells it the rules, and adds it to the mission.
/datum/ai_api_tool/job/assign/proc/enroll_mission_cyborgs(datum/ai_api_mission/mission, datum/ai_api_brain/ai/ai_brain, list/takers, goal_text)
	var/list/names = list()
	for(var/mob/living/silicon/robot/cyborg as anything in takers)
		names += cyborg.real_name
	for(var/index in 1 to length(takers))
		var/mob/living/silicon/robot/cyborg = takers[index]
		var/datum/ai_api_job/job = cyborg.ai_api_brain.get_jobs().open_job(mission.get_job_goal(), mission.get_job_done_when(), AI_API_MISSION_JOB_CHECK_SECONDS, null, ai_brain)
		mission.members += new /datum/ai_api_mission_member(cyborg, job)
		cyborg.ai_api_brain.queue_event(AI_API_EVENT_JOB_NEW, mission.get_orders_text(ai_brain, job, goal_text, index, names))
