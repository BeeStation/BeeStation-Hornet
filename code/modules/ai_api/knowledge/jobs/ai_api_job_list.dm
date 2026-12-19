/// Every job list that exists, so one timer can serve all brains.
GLOBAL_LIST_EMPTY(ai_api_job_lists)

/**
 * The jobs of one brain: the ones it does, the ones it handed to cyborgs, and the last few it closed.
 *
 * It lives outside the history, so compaction never loses it.
 */
/datum/ai_api_job_list
	/// The brain the jobs belong to. A weak reference, so the list never keeps a brain alive: the timer deletes the list when the brain is gone.
	var/datum/weakref/brain_ref
	/// Open jobs this brain does.
	var/list/datum/ai_api_job/jobs = list()
	/// Open jobs this brain owns but a cyborg does.
	var/list/datum/ai_api_job/delegated = list()
	/// The last few closed jobs, newest last.
	var/list/datum/ai_api_job/closed = list()
	/// Weakrefs of the objectives that already got a job, closed or not.
	var/list/datum/weakref/seen_objectives = list()

/datum/ai_api_job_list/New(datum/ai_api_brain/silicon/owner_brain)
	. = ..()
	brain_ref = WEAKREF(owner_brain)
	GLOB.ai_api_job_lists += src
	ai_api_start_job_timer()

/datum/ai_api_job_list/Destroy()
	GLOB.ai_api_job_lists -= src
	jobs = null
	delegated = null
	closed = null
	seen_objectives = null
	brain_ref = null
	return ..()

/// Returns the open job with that id ("J1" or "#J1"), looking at the jobs this brain does first, then the ones it handed out. Null if none.
/datum/ai_api_job_list/proc/find(raw_id)
	RETURN_TYPE(/datum/ai_api_job)
	if(!istext(raw_id))
		return null
	var/wanted = uppertext(trim(raw_id))
	if(copytext(wanted, 1, 2) == "#")
		wanted = copytext(wanted, 2)
	for(var/datum/ai_api_job/job as anything in jobs + delegated)
		if(job.id == wanted)
			return job
	return null

/// Returns TRUE if the brain cannot take another job.
/datum/ai_api_job_list/proc/is_full()
	return length(jobs) >= AI_API_JOB_MAX_OPEN

/// Adds an open job. The job goes in the assignee's list, and in the owner's too if an AI handed it out.
/datum/ai_api_job_list/proc/add(datum/ai_api_job/job)
	jobs += job

/// Records that this brain handed the job to a cyborg.
/datum/ai_api_job_list/proc/add_delegated(datum/ai_api_job/job)
	delegated += job

/// Takes a closed job out of the open lists and keeps it for the list action.
/datum/ai_api_job_list/proc/retire(datum/ai_api_job/job)
	if(!(job in jobs) && !(job in delegated))
		return
	jobs -= job
	delegated -= job
	closed += job
	while(length(closed) > AI_API_JOB_MAX_CLOSED)
		closed.Cut(1, 2)

/// Returns the open jobs that came from an objective.
/datum/ai_api_job_list/proc/get_objective_jobs()
	var/list/found = list()
	for(var/datum/ai_api_job/job as anything in jobs)
		if(job.objective)
			found += job
	return found

/// Returns the job that was opened for the objective, or null.
/datum/ai_api_job_list/proc/find_objective_job(datum/objective/objective)
	for(var/datum/ai_api_job/job as anything in jobs)
		if(job.get_objective() == objective)
			return job
	return null

/// Returns TRUE if the objective got a job before, which may be closed now.
/datum/ai_api_job_list/proc/has_seen_objective(datum/objective/objective)
	for(var/datum/weakref/seen as anything in seen_objectives)
		if(seen.resolve() == objective)
			return TRUE
	return FALSE

/// The jobs of the brain. Absolute var path so the brain file does not need editing. Made on first use.
/datum/ai_api_brain/silicon/var/datum/ai_api_job_list/jobs

/// Returns the jobs of this brain, making the list on first use.
/datum/ai_api_brain/silicon/proc/get_jobs()
	RETURN_TYPE(/datum/ai_api_job_list)
	if(!jobs)
		jobs = new(src)
	return jobs

/// Returns the brain the jobs belong to, or null if it is gone.
/datum/ai_api_job_list/proc/get_brain()
	RETURN_TYPE(/datum/ai_api_brain/silicon)
	var/datum/ai_api_brain/silicon/found = brain_ref?.resolve()
	return QDELETED(found) ? null : found
