/**
 * Objective jobs: one job for every objective of the body's antagonist roles that the game does not yet read as
 * complete. The game's check_completion() decides, never the objective's text.
 *
 * Antagonist datums are not ours to change, so the job timer looks for new objectives on each pass.
 */
/// Opens a job for each objective of the body that has no job yet and is not complete.
/datum/ai_api_job_list/proc/sync_objective_jobs()
	var/datum/ai_api_brain/silicon/job_brain = get_brain()
	var/mob/living/body = job_brain?.pawn
	if(!body?.mind)
		return
	for(var/datum/antagonist/antag as anything in body.mind.antag_datums)
		for(var/datum/objective/objective as anything in antag.objectives)
			if(is_full())
				return
			if(has_seen_objective(objective))
				continue
			seen_objectives += WEAKREF(objective)
			if(objective.completed || objective.check_completion())
				continue
			open_objective_job(job_brain, objective)

/// Opens the job for one objective and tells the brain to plan it.
/datum/ai_api_job_list/proc/open_objective_job(datum/ai_api_brain/silicon/job_brain, datum/objective/objective)
	var/goal_text = job_brain.escape_untrusted_text(objective.explanation_text, AI_API_JOB_MAX_TEXT)
	var/datum/ai_api_job/job = open_job(goal_text || "Complete your objective", AI_API_OBJECTIVE_DONE_WHEN, AI_API_OBJECTIVE_CHECK_SECONDS)
	job.objective = WEAKREF(objective)
	var/clock_text = ai_api_time_is_short() ? " [ai_api_get_round_clock_text()] Time is short." : ""
	job_brain.queue_event(AI_API_EVENT_JOB_NEW, "You have an objective that is not done: job [job.get_tag()] \"[job.goal]\".[clock_text] [AI_API_JOB_PLANNING_PROMPT] [get_objective_law_prompt(job_brain)]")

/// Returns what the AI's laws say about this job: law 0 requires it, or it may wait.
/datum/ai_api_job_list/proc/get_objective_law_prompt(datum/ai_api_brain/silicon/job_brain)
	var/mob/living/silicon/silicon_pawn = job_brain.pawn
	silicon_pawn.laws_sanity_check()
	return silicon_pawn.laws.zeroth ? AI_API_JOB_LAW_ZERO_PROMPT : AI_API_JOB_NO_ZERO_PROMPT
