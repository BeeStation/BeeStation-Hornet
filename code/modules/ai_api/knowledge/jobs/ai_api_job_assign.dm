/**
 * assign_job: the AI opens a job on one of its Claude cyborgs. The pings go to the cyborg, and the AI hears once when
 * the cyborg completes or fails it. The order is also shown in Binary, for the players only.
 */
/datum/ai_api_tool/job/assign
	name = "assign_job"
	description = "Give a Claude cyborg a job; you hear when it closes. Shown in Binary. Not for player cyborgs. mission: planner-only attack order."

/datum/ai_api_tool/job/assign/build_input_schema()
	return make_schema(list(
		"cyborg" = text_property("The cyborg's name from cyborg_list.", AI_API_JOB_MAX_TARGET),
		"goal" = text_property("What the cyborg is to do.", AI_API_JOB_MAX_TEXT),
		"done_when" = text_property("How you will both know it is done.", AI_API_JOB_MAX_TEXT),
		"check_every" = number_property("Seconds between pings.", AI_API_JOB_MIN_CHECK_SECONDS, AI_API_JOB_MAX_CHECK_SECONDS),
		"steps" = list("type" = "array", "description" = "The plan in order.", "maxItems" = AI_API_JOB_MAX_STEPS, "items" = text_property("One step.", AI_API_JOB_MAX_TEXT)),
		"check" = make_check_schema(),
		"mission" = make_mission_schema(),
	), list("cyborg", "goal", "done_when"))

/datum/ai_api_tool/job/assign/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/ai/ai_brain = brain
	if(!istype(ai_brain) || !isAI(ai_brain.pawn))
		return error("Only an AI can assign jobs. A cyborg opens its own with job start.")
	if(!isnull(input["mission"]))
		return start_mission(ai_brain, input)
	var/mob/living/silicon/robot/cyborg = find_cyborg(ai_brain, input)
	if(istext(cyborg))
		return error(cyborg)
	var/datum/ai_api_brain/silicon/borg_brain = cyborg.ai_api_brain
	if(!borg_brain)
		return error("[cyborg.real_name] is player-controlled or has no brain, so it cannot be given a job. Tell it what you need on Binary with say_radio.")
	var/datum/ai_api_job_list/borg_jobs = borg_brain.get_jobs()
	if(borg_jobs.is_full())
		return error("[cyborg.real_name] already has [AI_API_JOB_MAX_OPEN] open jobs. Wait for it to finish some.")
	return open_for_cyborg(ai_brain, cyborg, borg_brain, borg_jobs, input)

/// Returns the connected cyborg the input names, or error text. Human-controlled cyborgs are refused here.
/datum/ai_api_tool/job/assign/proc/find_cyborg(datum/ai_api_brain/ai/ai_brain, list/input)
	var/query = get_text_arg(input, "cyborg", AI_API_JOB_MAX_TARGET)
	if(!query)
		return "Job not assigned: [describe_text_arg_problem(input, "cyborg", AI_API_JOB_MAX_TARGET)] Use a name from cyborg_list."
	var/mob/living/silicon/ai/ai = ai_brain.pawn
	var/list/cyborgs = list()
	var/list/names = list()
	for(var/mob/living/silicon/robot/candidate as anything in ai.connected_robots)
		cyborgs += candidate
		names += candidate.real_name
	var/list/hits = ai_api_watch_match(names, query)
	if(!length(hits))
		var/list/all_indexes = list()
		for(var/index in 1 to length(names))
			all_indexes += index
		return "None of your cyborgs is called [echo_text(query)]. Yours: [length(names) ? ai_api_job_list_names(ai_brain, names, all_indexes) : "none"]. Use cyborg_list."
	if(length(hits) > 1)
		return "[echo_text(query)] matches several cyborgs: [ai_api_job_list_names(ai_brain, names, hits)]. Use the full name."
	var/mob/living/silicon/robot/cyborg = cyborgs[hits[1]]
	if(cyborg.client)
		return "[cyborg.real_name] is controlled by a player, so it cannot be given a job. Ask them on Binary with say_radio channel Binary."
	if(cyborg.stat == DEAD)
		return "[cyborg.real_name] is dead. Pick another cyborg."
	return cyborg

/// Opens the job on the cyborg's list, tells the cyborg, and shows the order in Binary.
/datum/ai_api_tool/job/assign/proc/open_for_cyborg(datum/ai_api_brain/ai/ai_brain, mob/living/silicon/robot/cyborg, datum/ai_api_brain/silicon/borg_brain, datum/ai_api_job_list/borg_jobs, list/input)
	var/goal = get_text_arg(input, "goal", AI_API_JOB_MAX_TEXT)
	if(!goal)
		return error("Job not assigned: [describe_text_arg_problem(input, "goal", AI_API_JOB_MAX_TEXT)]")
	var/done_when = get_text_arg(input, "done_when", AI_API_JOB_MAX_TEXT)
	if(!done_when)
		return error("Job not assigned: [describe_text_arg_problem(input, "done_when", AI_API_JOB_MAX_TEXT)] Say how you will know it is done.")
	var/check_seconds = AI_API_JOB_DEFAULT_CHECK_SECONDS
	if(!isnull(input["check_every"]))
		check_seconds = get_number_arg(input, "check_every", AI_API_JOB_MIN_CHECK_SECONDS, AI_API_JOB_MAX_CHECK_SECONDS)
		if(isnull(check_seconds))
			return error("Job not assigned: [describe_number_arg_problem(input, "check_every", AI_API_JOB_MIN_CHECK_SECONDS, AI_API_JOB_MAX_CHECK_SECONDS)]")
	var/list/steps = parse_steps(input)
	if(istext(steps))
		return error("Job not assigned: [steps]")
	var/datum/ai_api_job_check/check = parse_check(ai_brain, input)
	if(istext(check))
		return error("Job not assigned: [check]")
	var/datum/ai_api_job/job = borg_jobs.open_job(goal, done_when, check_seconds, steps, ai_brain)
	job.check = check
	borg_brain.queue_event(AI_API_EVENT_JOB_NEW, "[ai_brain.source_name] gave you job [job.get_tag()] \"[goal]\". Done when: [done_when]. [length(steps) ? "Steps: [steps.Join("; ")]. " : ""][AI_API_JOB_ASSIGNED_ADVICE] Close it with job complete or fail.")
	ai_api_binary_send(ai_brain.pawn, "[cyborg.real_name]: [goal]", list())
	return success("Gave job [job.get_tag()] to [cyborg.real_name]. It pings them every [round(check_seconds / 60, 0.1)] min, and you hear when they complete or fail it.[check ? " The game checks \"[check.label]\" itself." : ""]")
