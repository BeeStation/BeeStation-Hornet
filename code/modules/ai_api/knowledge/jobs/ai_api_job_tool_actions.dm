// What each action of the job tool does.

/// Returns the plan from the input as a list of text, null if there is none, or error text if it is wrong.
/datum/ai_api_tool/job/proc/parse_steps(list/input)
	var/raw_steps = input?["steps"]
	if(isnull(raw_steps))
		return null
	if(!islist(raw_steps) || !length(raw_steps) || length(raw_steps) > AI_API_JOB_MAX_STEPS)
		return "steps must be a list of 1 to [AI_API_JOB_MAX_STEPS] short texts."
	var/list/parsed = list()
	for(var/raw_step in raw_steps)
		if(!istext(raw_step) || !length(trim(raw_step)) || length(trim(raw_step)) > AI_API_JOB_MAX_TEXT)
			return "Each step must be text of 1 to [AI_API_JOB_MAX_TEXT] characters."
		parsed += trim(raw_step)
	return parsed

/// Returns the game check the input asks for, null if it asks for none, or error text if it is wrong.
/datum/ai_api_tool/job/proc/parse_check(datum/ai_api_brain/silicon/brain, list/input)
	var/list/check_input = input?["check"]
	if(isnull(check_input))
		return null
	if(!islist(check_input))
		return "check must be an object like {kind: person_in_sleeper, target: a name}. Kinds: [english_list(assoc_to_keys(ai_api_job_check_kinds()))]."
	var/kind = get_choice_arg(check_input, "kind", assoc_to_keys(ai_api_job_check_kinds()))
	if(!kind)
		return "check kind must be one of: [english_list(assoc_to_keys(ai_api_job_check_kinds()))], not [echo_text(check_input["kind"])]."
	var/datum/ai_api_job_check/check = ai_api_make_job_check(kind)
	var/problem = check.setup(src, brain, check_input)
	if(problem)
		qdel(check)
		return problem
	return check

/// Opens a job for the brain.
/datum/ai_api_tool/job/proc/start_job(datum/ai_api_brain/silicon/brain, datum/ai_api_job_list/job_list, list/input)
	var/goal = get_text_arg(input, "goal", AI_API_JOB_MAX_TEXT)
	if(!goal)
		return error("Job not opened: [describe_text_arg_problem(input, "goal", AI_API_JOB_MAX_TEXT)]")
	var/done_when = get_text_arg(input, "done_when", AI_API_JOB_MAX_TEXT)
	if(!done_when)
		return error("Job not opened: [describe_text_arg_problem(input, "done_when", AI_API_JOB_MAX_TEXT)] Say how you will know it is done.")
	var/check_seconds = AI_API_JOB_DEFAULT_CHECK_SECONDS
	if(!isnull(input["check_every"]))
		check_seconds = get_number_arg(input, "check_every", AI_API_JOB_MIN_CHECK_SECONDS, AI_API_JOB_MAX_CHECK_SECONDS)
		if(isnull(check_seconds))
			return error("Job not opened: [describe_number_arg_problem(input, "check_every", AI_API_JOB_MIN_CHECK_SECONDS, AI_API_JOB_MAX_CHECK_SECONDS)]")
	if(job_list.is_full())
		return error("You already have [AI_API_JOB_MAX_OPEN] open jobs. Complete or fail one first: [describe_open_ids(job_list)].")
	var/list/steps = parse_steps(input)
	if(istext(steps))
		return error("Job not opened: [steps]")
	var/datum/ai_api_job_check/check = parse_check(brain, input)
	if(istext(check))
		return error("Job not opened: [check]")
	var/datum/ai_api_job/job = job_list.open_job(goal, done_when, check_seconds, steps)
	job.check = check
	return success("Opened job [job.get_tag()]. It pings you every [round(check_seconds / 60, 0.1)] min until you close it.[check ? " The game checks \"[check.label]\" itself and closes it when it holds." : ""]")

/// Records progress, a finished step or a new plan.
/datum/ai_api_tool/job/proc/progress_job(datum/ai_api_brain/silicon/brain, datum/ai_api_job/job, list/input)
	if(!job.is_managed_by(brain))
		return error("Job [job.get_tag()] is assigned to another brain. Only it can report progress.")
	var/note = isnull(input["note"]) ? "" : get_text_arg(input, "note", AI_API_JOB_MAX_NOTE)
	if(isnull(note))
		return error("[describe_text_arg_problem(input, "note", AI_API_JOB_MAX_NOTE)]")
	var/list/steps = parse_steps(input)
	if(istext(steps))
		return error(steps)
	var/step_done = get_bool_arg(input, "step_done", FALSE)
	if(isnull(step_done))
		return error(describe_bool_arg_problem(input, "step_done"))
	if(!length(note) && !step_done && !length(steps))
		return error("Give a note saying what changed, step_done true, or steps with a new plan.")
	if(length(steps))
		job.set_steps(steps)
	if(step_done && !job.finish_step())
		return error("Job [job.get_tag()] has no current step to finish. Give steps first, or only a note.")
	job.note_progress(note)
	return success("Noted on [job.get_tag()]. [job.get_step_text() ? "Now [job.get_step_text()]." : "Pings start over."]")

/// Closes the job as done, after checking the game agrees.
/datum/ai_api_tool/job/proc/complete_job(datum/ai_api_brain/silicon/brain, datum/ai_api_job/job, list/input)
	if(!job.is_managed_by(brain))
		return error("Job [job.get_tag()] is assigned to [job.get_assignee_name()], who closes it. Use fail to cancel it.")
	var/result = get_text_arg(input, "result", AI_API_JOB_MAX_NOTE)
	if(!result)
		return error("Job not closed: [describe_text_arg_problem(input, "result", AI_API_JOB_MAX_NOTE)] Say what you checked.")
	var/datum/objective/linked = job.get_objective()
	if(linked && !(linked.completed || linked.check_completion()))
		return error("The game still reads this objective as NOT complete, whatever its text says. Keep working on it, or fail the job with a reason.")
	if(job.check && job.check.get_state() == AI_API_CHECK_PENDING)
		return error("The game's check says it is not done yet. Fix that, or fail the job with a reason.")
	job.close(AI_API_JOB_COMPLETED, result, FALSE, brain)
	return success("Closed job [job.get_tag()] as completed.")

/// Closes the job as failed, or cancels a job handed to a cyborg.
/datum/ai_api_tool/job/proc/fail_job(datum/ai_api_brain/silicon/brain, datum/ai_api_job/job, list/input)
	var/reason = get_text_arg(input, "reason", AI_API_JOB_MAX_NOTE)
	if(!reason)
		return error("Job not closed: [describe_text_arg_problem(input, "reason", AI_API_JOB_MAX_NOTE)] Say why it cannot be done.")
	job.close(AI_API_JOB_FAILED, reason, FALSE, brain)
	ai_api_mission_job_failed(job, brain)
	return success("Closed job [job.get_tag()] as failed.")

/// Pauses the pings of a job for a while.
/datum/ai_api_tool/job/proc/snooze_job(datum/ai_api_brain/silicon/brain, datum/ai_api_job/job, list/input)
	var/seconds = get_number_arg(input, "seconds", AI_API_JOB_MIN_SNOOZE_SECONDS, AI_API_JOB_MAX_SNOOZE_SECONDS)
	if(isnull(seconds))
		return error("Not snoozed: [describe_number_arg_problem(input, "seconds", AI_API_JOB_MIN_SNOOZE_SECONDS, AI_API_JOB_MAX_SNOOZE_SECONDS)]")
	if(!job.is_managed_by(brain))
		return error("Job [job.get_tag()] is assigned to [job.get_assignee_name()], who snoozes it.")
	if(job.objective && ai_api_time_is_short())
		return error("Time is short: [ai_api_get_round_clock_text()] Work on this objective now instead of snoozing it.")
	job.snooze_until(world.time + seconds SECONDS)
	return success("Job [job.get_tag()] is quiet until round time [ai_api_format_round_time(job.snoozed_until - SSticker.round_start_time)]. It stays in your list.")

/// Returns the open jobs, then the last closed ones, one line each.
/datum/ai_api_tool/job/proc/describe_jobs(datum/ai_api_job_list/job_list)
	var/list/lines = list()
	for(var/datum/ai_api_job/job as anything in job_list.jobs + job_list.delegated)
		lines += copytext(job.get_context_line(job_list.get_brain()), 3)
	for(var/datum/ai_api_job/job as anything in job_list.closed)
		lines += "[job.get_tag()] [job.status]: \"[job.goal]\" - [job.closing_text]"
	return length(lines) ? lines.Join("\n") : "You have no jobs."
