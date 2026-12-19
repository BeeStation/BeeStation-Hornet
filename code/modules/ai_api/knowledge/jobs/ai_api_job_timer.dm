/**
 * The one timer all job lists share. Each pass looks at the clock, then at every job: the game checks, the objectives
 * and the pings that are due.
 */
/// Id of the shared timer, or null while it is stopped.
GLOBAL_VAR(ai_api_job_timer)

/// Starts the shared timer if it is not running.
/proc/ai_api_start_job_timer()
	if(GLOB.ai_api_job_timer)
		return
	GLOB.ai_api_job_timer = addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_job_pass)), AI_API_JOB_TICK, TIMER_LOOP | TIMER_STOPPABLE)

/// The body of the shared timer. Stops the timer when no brain has a job list.
/proc/ai_api_job_pass()
	ai_api_check_time_pressure()
	for(var/datum/ai_api_job_list/job_list as anything in GLOB.ai_api_job_lists.Copy())
		job_list.run_pass()
	if(!length(GLOB.ai_api_job_lists))
		deltimer(GLOB.ai_api_job_timer)
		GLOB.ai_api_job_timer = null

/// One pass for this list. A list whose brain is gone fails its jobs and deletes itself.
/datum/ai_api_job_list/proc/run_pass()
	var/datum/ai_api_brain/silicon/job_brain = get_brain()
	if(!job_brain)
		for(var/datum/ai_api_job/job as anything in jobs.Copy())
			job.close(AI_API_JOB_FAILED, "[job.get_assignee_name()] is gone.")
		qdel(src)
		return
	if(!job_brain.is_attached())
		return
	sync_objective_jobs()
	for(var/datum/ai_api_job/job as anything in jobs.Copy())
		job.run_pass()

/// One pass for the job: lets the game close it if it can, then pings if it is due.
/datum/ai_api_job/proc/run_pass()
	if(!is_open() || run_game_checks())
		return
	if(is_snoozed() || world.time < next_ping)
		return
	send_ping()

/// Looks at the objective and the game check. Returns TRUE if the job was closed.
/datum/ai_api_job/proc/run_game_checks()
	var/datum/objective/linked = get_objective()
	if(objective)
		if(QDELETED(linked))
			close(AI_API_JOB_FAILED, "The objective no longer exists.", TRUE)
			return TRUE
		if(linked.completed || linked.check_completion())
			close(AI_API_JOB_COMPLETED, "The game now reads this objective complete.", TRUE)
			return TRUE
	if(!check)
		return FALSE
	switch(check.run_if_due())
		if(AI_API_CHECK_MET)
			close(AI_API_JOB_COMPLETED, check.get_met_text(), TRUE)
			return TRUE
		if(AI_API_CHECK_GONE)
			close(AI_API_JOB_FAILED, check.get_gone_text(), TRUE)
			return TRUE
	return FALSE

/// Tells the assignee the job is still open. After AI_API_JOB_ESCALATE_AFTER pings with no progress the ping becomes normal priority.
/datum/ai_api_job/proc/send_ping()
	var/datum/ai_api_brain/silicon/assignee_brain = get_assignee()
	if(!assignee_brain?.is_attached())
		return
	unanswered_pings++
	next_ping = world.time + check_every
	var/overdue = unanswered_pings > AI_API_JOB_ESCALATE_AFTER
	assignee_brain.queue_event(overdue ? AI_API_EVENT_JOB_OVERDUE : AI_API_EVENT_JOB_PING, get_ping_text(overdue))

/// Returns the text of a ping: what the job is, how long it has been open, what is left and what to do.
/datum/ai_api_job/proc/get_ping_text(overdue)
	var/list/parts = list("Job [get_tag()] \"[goal]\"[objective ? " [AI_API_TIERS_OBJECTIVE_MARK]" : ""]: [get_minutes_open()] min open.")
	if(overdue)
		parts += "No progress for [unanswered_pings - 1] checks: it is overdue."
	parts += "Done when: [done_when]."
	if(current_step)
		parts += "Now [get_step_text()]."
	if(length(check?.status_text))
		parts += "[check.status_text]"
	parts += "Last progress: [get_last_note()]."
	parts += "Check it, then job progress, complete or fail."
	if(is_delegated())
		parts += AI_API_JOB_ASSIGNED_ADVICE
	return parts.Join(" ")

/// Returns the name of the brain that does the job, for texts.
/datum/ai_api_job/proc/get_assignee_name()
	return get_assignee()?.source_name || "The assignee"
