/**
 * A game check written in code: a callback the job timer calls at the job's interval.
 *
 * The callback returns TRUE when the job is done. Any other text it returns is a status for the pings, and a falsy
 * value means not done yet. Code opens such a job with ai_api_open_job_with_check().
 */
/datum/ai_api_job_check/callback
	kind = "callback"
	/// Called with no arguments. Returns TRUE when done, or text describing where things stand.
	var/datum/callback/test
	/// What the close event says when the test passes.
	var/met_text = "The condition holds."

/datum/ai_api_job_check/callback/Destroy()
	test = null
	return ..()

/datum/ai_api_job_check/callback/get_state()
	var/datum/object = test?.object
	if(!test || (istype(object) && QDELETED(object)))
		return AI_API_CHECK_GONE
	var/result = test.Invoke()
	if(result == TRUE)
		return AI_API_CHECK_MET
	status_text = istext(result) ? result : ""
	return AI_API_CHECK_PENDING

/datum/ai_api_job_check/callback/get_met_text()
	return met_text

/datum/ai_api_job_check/callback/get_gone_text()
	return "What this job checked no longer exists."

/**
 * Opens a job on the brain that the game closes by calling the callback, and returns it, or null if the brain
 * cannot take another job. The callback is called every check_every_seconds. It returns TRUE when the job is done,
 * or a status text the pings repeat. met_text is what the close event says.
 */
/proc/ai_api_open_job_with_check(datum/ai_api_brain/silicon/brain, goal, done_when, datum/callback/check, check_every_seconds = AI_API_JOB_MIN_CHECK_SECONDS, met_text)
	var/datum/ai_api_job_list/job_list = brain?.get_jobs()
	if(!job_list || job_list.is_full())
		return null
	var/datum/ai_api_job/job = job_list.open_job(goal, done_when, check_every_seconds)
	var/datum/ai_api_job_check/callback/job_check = new
	job_check.test = check
	job_check.interval = check_every_seconds SECONDS
	if(met_text)
		job_check.met_text = met_text
	job.check = job_check
	return job
