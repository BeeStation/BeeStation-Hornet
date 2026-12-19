// Opening and closing jobs, and telling the brains who care.

/// Opens a job for the brain of this list. owner_brain gets told when it closes, and defaults to the same brain. Returns the job.
/datum/ai_api_job_list/proc/open_job(goal, done_when, check_seconds, list/steps, datum/ai_api_brain/silicon/owner_brain)
	var/datum/ai_api_brain/silicon/assignee_brain = get_brain()
	var/datum/ai_api_job/job = new(goal, done_when, check_seconds, assignee_brain, owner_brain || assignee_brain)
	if(length(steps))
		job.set_steps(steps)
	add(job)
	if(job.is_delegated())
		owner_brain.get_jobs().add_delegated(job)
	return job

/// Closes the job as completed or failed, and tells whoever needs to know. text is the result or the reason.
/// by_game is TRUE when the game's own check closed it. closer is the brain that closed it, if a brain did.
/datum/ai_api_job/proc/close(outcome, text, by_game = FALSE, datum/ai_api_brain/closer)
	if(!is_open())
		return
	status = outcome
	closing_text = text
	QDEL_NULL(check)
	var/datum/ai_api_brain/silicon/assignee_brain = get_assignee()
	var/datum/ai_api_brain/silicon/owner_brain = get_owner()
	assignee_brain?.get_jobs().retire(src)
	owner_brain?.get_jobs().retire(src)
	announce_close(by_game, closer, assignee_brain, owner_brain)

/// Tells the other side that the job closed. The game's closes reach the owner and the assignee. A cyborg's reach the owner, and a cancel by the owner reaches the cyborg.
/datum/ai_api_job/proc/announce_close(by_game, datum/ai_api_brain/closer, datum/ai_api_brain/silicon/assignee_brain, datum/ai_api_brain/silicon/owner_brain)
	if(by_game)
		var/game_message = "The game closed job [get_tag()] \"[goal]\" as [status]: [closing_text]"
		owner_brain?.queue_event(AI_API_EVENT_JOB_CLOSED, game_message)
		if(is_delegated())
			assignee_brain?.queue_event(AI_API_EVENT_JOB_CLOSED, game_message)
		return
	if(!is_delegated())
		return
	if(closer && closer == owner_brain)
		assignee_brain?.queue_event(AI_API_EVENT_JOB_CLOSED, "[owner_brain.source_name] cancelled job [get_tag()] \"[goal]\": [closing_text] Stop working on it.")
		return
	owner_brain?.queue_event(AI_API_EVENT_JOB_CLOSED, "[get_assignee_name()] [status] job [get_tag()] \"[goal]\": [closing_text]")
