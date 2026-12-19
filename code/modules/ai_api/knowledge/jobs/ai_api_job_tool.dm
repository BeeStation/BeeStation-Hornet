/**
 * The job tool: every order or promise is a job, kept until it is checked and closed.
 *
 * The actions are in ai_api_job_tool_actions.dm. Used by the AI and by cyborgs.
 */
/datum/ai_api_tool/job
	name = "job"
	description = "Track an order or promise until checked done (start, progress, complete, fail, snooze, list). Pings you until closed."

/datum/ai_api_tool/job/build_input_schema()
	return make_schema(list(
		"action" = choice_property("What to do.", list(AI_API_JOB_ACTION_START, AI_API_JOB_ACTION_PROGRESS, AI_API_JOB_ACTION_COMPLETE, AI_API_JOB_ACTION_FAIL, AI_API_JOB_ACTION_SNOOZE, AI_API_JOB_ACTION_LIST)),
		"id" = text_property("Job id such as J1. All but start and list.", AI_API_JOB_MAX_TARGET),
		"goal" = text_property("start: what is to be done.", AI_API_JOB_MAX_TEXT),
		"done_when" = text_property("start: how you will know it is done.", AI_API_JOB_MAX_TEXT),
		"check_every" = number_property("start: seconds between pings.", AI_API_JOB_MIN_CHECK_SECONDS, AI_API_JOB_MAX_CHECK_SECONDS),
		"steps" = list("type" = "array", "description" = "start or progress: the plan in order.", "maxItems" = AI_API_JOB_MAX_STEPS, "items" = text_property("One step.", AI_API_JOB_MAX_TEXT)),
		"check" = make_check_schema(),
		"note" = text_property("progress: what changed.", AI_API_JOB_MAX_NOTE),
		"step_done" = list("type" = "boolean", "description" = "progress: the current step is done."),
		"result" = text_property("complete: what you checked.", AI_API_JOB_MAX_NOTE),
		"reason" = text_property("fail: why it cannot be done.", AI_API_JOB_MAX_NOTE),
		"seconds" = number_property("snooze: pause pings this long.", AI_API_JOB_MIN_SNOOZE_SECONDS, AI_API_JOB_MAX_SNOOZE_SECONDS),
	), list("action"))

/// Returns the schema of the game check a job can start with.
/datum/ai_api_tool/job/proc/make_check_schema()
	return list("type" = "object", "description" = "start: the game checks done_when itself and closes the job.", "properties" = list(
		"kind" = choice_property("What to check.", assoc_to_keys(ai_api_job_check_kinds())),
		"target" = text_property("A name, #handle, area or x,y.", AI_API_JOB_MAX_TARGET),
		"percent" = number_property("person_health_above: health percent.", AI_API_JOB_MIN_HEALTH_PERCENT, AI_API_JOB_MAX_HEALTH_PERCENT),
	), "required" = list("kind"))

/// Noting progress tells the model nothing new, so only that action is held. Decided per call, as one response may hold several.
/datum/ai_api_tool/job/is_fire_and_forget(list/input)
	return islist(input) && input["action"] == AI_API_JOB_ACTION_PROGRESS

/datum/ai_api_tool/job/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/silicon/silicon_brain = brain
	if(!istype(silicon_brain))
		return error("Jobs are only for silicon brains.")
	var/action = get_choice_arg(input, "action", list(AI_API_JOB_ACTION_START, AI_API_JOB_ACTION_PROGRESS, AI_API_JOB_ACTION_COMPLETE, AI_API_JOB_ACTION_FAIL, AI_API_JOB_ACTION_SNOOZE, AI_API_JOB_ACTION_LIST))
	if(!action)
		return error("action must be one of: start, progress, complete, fail, snooze, list, not [echo_text(input?["action"])].")
	var/datum/ai_api_job_list/job_list = silicon_brain.get_jobs()
	switch(action)
		if(AI_API_JOB_ACTION_START)
			return start_job(silicon_brain, job_list, input)
		if(AI_API_JOB_ACTION_LIST)
			return success(describe_jobs(job_list))
	var/datum/ai_api_job/job = job_list.find(input["id"])
	if(!job)
		return error("No open job [echo_text(input["id"])]. Open jobs: [describe_open_ids(job_list)]. Use job action list.")
	switch(action)
		if(AI_API_JOB_ACTION_PROGRESS)
			return progress_job(silicon_brain, job, input)
		if(AI_API_JOB_ACTION_COMPLETE)
			return complete_job(silicon_brain, job, input)
		if(AI_API_JOB_ACTION_FAIL)
			return fail_job(silicon_brain, job, input)
		if(AI_API_JOB_ACTION_SNOOZE)
			return snooze_job(silicon_brain, job, input)
	return error("This action is not implemented.")

/// Returns the ids of the open jobs, or "none".
/datum/ai_api_tool/job/proc/describe_open_ids(datum/ai_api_job_list/job_list)
	var/list/tags = list()
	for(var/datum/ai_api_job/job as anything in job_list.jobs + job_list.delegated)
		tags += job.get_tag()
	return length(tags) ? tags.Join(", ") : "none"
