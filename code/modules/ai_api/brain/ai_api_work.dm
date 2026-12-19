/**
 * A chunk-by-chunk job for the AI API work subsystem (SSai_api_work): anything expensive a tool or a walk needs, such
 * as a route search or a big entity search. The subsystem calls run_step() until it returns TRUE, a tick at a time, so
 * no job can take the whole tick however big it is.
 *
 * Subtypes override run_step() and keep their progress on the datum. When the job ends, on_done is invoked with the job.
 * Read error_text there: it is set if the job was cancelled or broke, and result holds what the job produced otherwise.
 */
/datum/ai_api_work
	/// The brain or mob the job belongs to. Jobs are counted per owner, and cancelled when the owner is deleted.
	var/datum/owner
	/// Called with the job when it finishes or is cancelled. Null if nobody waits for it.
	var/datum/callback/on_done
	/// Units of work run_step() may do per call.
	var/step_budget = AI_API_WORK_STEP_BUDGET
	/// What the job produced, as its subtype defines.
	var/result
	/// Why the job ended without a result, or null.
	var/error_text
	/// TRUE while the job sits in the subsystem's queue.
	var/queued = FALSE

/datum/ai_api_work/Destroy()
	on_done = null
	owner = null
	return ..()

/// Does at most step_budget units of work. Returns TRUE when the job is finished. Never sleeps and never loops without a bound.
/datum/ai_api_work/proc/run_step()
	return TRUE

/// Calls the on_done callback with this job. Called by the subsystem once run_step() returned TRUE.
/datum/ai_api_work/proc/finish()
	var/datum/callback/callback = on_done
	on_done = null
	callback?.Invoke(src)

/// Ends the job early with the reason. on_done is told unless silent, which is for a job that a newer one replaces.
/datum/ai_api_work/proc/cancel(reason, silent = FALSE)
	error_text = reason
	if(silent)
		on_done = null
		return
	finish()
