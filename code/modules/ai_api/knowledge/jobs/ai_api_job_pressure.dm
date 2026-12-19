/**
 * Time pressure: when the shuttle is called or the round runs long, snoozed objective jobs wake and the brains that
 * have objectives hear that time is short. The two causes are tracked apart, so a recall followed by a new call
 * tells them again.
 */
/// TRUE once the round passed AI_API_ROUND_LATE_TIME and brains were told.
GLOBAL_VAR_INIT(ai_api_round_late_told, FALSE)
/// TRUE while the shuttle is called and brains were told.
GLOBAL_VAR_INIT(ai_api_shuttle_called_told, FALSE)

/// Looks at the clock. When a cause of pressure turns on, wakes the objective jobs and tells their brains once.
/proc/ai_api_check_time_pressure()
	var/shuttle_called = ai_api_shuttle_is_called()
	var/round_late = ai_api_get_round_time() >= AI_API_ROUND_LATE_TIME
	var/pressure_started = (shuttle_called && !GLOB.ai_api_shuttle_called_told) || (round_late && !GLOB.ai_api_round_late_told)
	GLOB.ai_api_shuttle_called_told = shuttle_called
	GLOB.ai_api_round_late_told ||= round_late
	if(pressure_started)
		for(var/datum/ai_api_job_list/job_list as anything in GLOB.ai_api_job_lists)
			job_list.announce_time_pressure()

/// Returns TRUE while something makes time short.
/proc/ai_api_time_is_short()
	return ai_api_shuttle_is_called() || ai_api_get_round_time() >= AI_API_ROUND_LATE_TIME

/// Wakes the snoozed objective jobs of this list and tells the brain, if it has objective jobs.
/datum/ai_api_job_list/proc/announce_time_pressure()
	var/datum/ai_api_brain/silicon/job_brain = get_brain()
	var/list/objective_jobs = get_objective_jobs()
	if(!job_brain || !length(objective_jobs))
		return
	var/list/lines = list()
	for(var/datum/ai_api_job/job as anything in objective_jobs)
		job.wake()
		lines += "[job.get_tag()] \"[job.goal]\""
	job_brain.queue_event(AI_API_EVENT_TIME_SHORT, "Time is short. [ai_api_get_round_clock_text()] Objectives not done: [lines.Join(", ")]. Plan what you can still finish and work on it now.")
