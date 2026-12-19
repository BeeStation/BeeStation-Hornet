/**
 * Follow-through for claimed requests: a claimed request opens a job on the claimer, so it is not dropped.
 *
 * Where the game can tell that the request is dealt with (the person is treated, the area has power) the game closes the job.
 * Otherwise the job pings the claimer until the claimer completes it.
 */

/// Opens the job of a request this cyborg just claimed, and returns it, or null if the need is not a request, already has a job, or the cyborg cannot take another.
/datum/ai_api_brain/cyborg/proc/open_request_job(datum/ai_api_need/need)
	if(!need || need.kind != AI_API_NEED_REQUEST || need.job_opened)
		return null
	var/goal = copytext("Deal with the request: [need.summary]", 1, AI_API_JOB_MAX_TEXT + 1)
	var/datum/ai_api_job/job
	if(need.request_check == AI_API_REQUEST_CHECK_NONE)
		job = open_plain_request_job(goal)
	else
		job = ai_api_open_job_with_check(src, goal, "The game checks it, or you confirm it on the radio.", CALLBACK(need, TYPE_PROC_REF(/datum/ai_api_need, is_request_resolved)), AI_API_REQUEST_CHECK_SECONDS, "The request is dealt with.")
	need.job_opened = !!job
	return job

/// Opens a job that pings until the cyborg completes it.
/datum/ai_api_brain/cyborg/proc/open_plain_request_job(goal)
	var/datum/ai_api_job_list/job_list = get_jobs()
	if(!job_list || job_list.is_full())
		return null
	return job_list.open_job(goal, "You did what was asked, then say so and complete this job.", AI_API_REQUEST_PING_SECONDS)
