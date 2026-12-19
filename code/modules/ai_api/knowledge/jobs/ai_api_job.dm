GLOBAL_VAR_INIT(ai_api_job_next_id, 1)

/**
 * One thing a brain promised or was told to do, kept until somebody closes it.
 *
 * It pings its assignee every check_every until it is closed. A game check (see ai_api_job_check.dm) or an objective
 * can close it without the model.
 */
/datum/ai_api_job
	/// Short number the model names the job by, shown as "#J1". Unique in the round.
	var/id
	/// What is to be done.
	var/goal
	/// How anybody can tell it is done.
	var/done_when
	/// The steps in order, as text. Empty if the job has none.
	var/list/steps = list()
	/// Number of the step being worked on, counted from 1. 0 while there are no steps.
	var/current_step = 0
	/// The latest progress notes, oldest first.
	var/list/notes = list()
	/// Ticks of world.time between pings.
	var/check_every = AI_API_JOB_DEFAULT_CHECK_SECONDS SECONDS
	/// world.time when the job was opened.
	var/opened_at = 0
	/// world.time at which the next ping is due.
	var/next_ping = 0
	/// Pings sent since the last progress.
	var/unanswered_pings = 0
	/// world.time until which the job does not ping. 0 when it is awake.
	var/snoozed_until = 0
	/// AI_API_JOB_OPEN, AI_API_JOB_COMPLETED or AI_API_JOB_FAILED.
	var/status = AI_API_JOB_OPEN
	/// The brain that does the job and gets the pings.
	var/datum/weakref/assignee
	/// The brain that gets told when the job closes. The same as assignee unless an AI handed the job out.
	var/datum/weakref/owner
	/// The game's own test of done_when, or null.
	var/datum/ai_api_job_check/check
	/// What the job ended with: the result, or the reason it failed. Empty while it is open.
	var/closing_text = ""
	/// The objective this job was opened for, or null. The game's check_completion() decides when it is done.
	var/datum/weakref/objective

/datum/ai_api_job/New(goal, done_when, check_every_seconds, datum/ai_api_brain/assignee_brain, datum/ai_api_brain/owner_brain)
	. = ..()
	id = "J[GLOB.ai_api_job_next_id++]"
	src.goal = goal
	src.done_when = done_when
	check_every = check_every_seconds SECONDS
	opened_at = world.time
	next_ping = world.time + check_every
	assignee = WEAKREF(assignee_brain)
	owner = WEAKREF(owner_brain || assignee_brain)

/datum/ai_api_job/Destroy()
	QDEL_NULL(check)
	assignee = null
	owner = null
	objective = null
	return ..()

/// Returns the brain that does the job, or null if it is gone.
/datum/ai_api_job/proc/get_assignee()
	RETURN_TYPE(/datum/ai_api_brain)
	var/datum/ai_api_brain/found = assignee?.resolve()
	return QDELETED(found) ? null : found

/// Returns TRUE if the brain may act on the job as its own: it is the assignee, or the other mind of the same AI. The front desk and the planner share their jobs.
/datum/ai_api_job/proc/is_managed_by(datum/ai_api_brain/brain)
	var/datum/ai_api_brain/found = get_assignee()
	if(found == brain)
		return TRUE
	var/datum/ai_api_brain/ai/mind = brain
	var/datum/ai_api_brain/ai/assigned_mind = found
	return istype(mind) && istype(assigned_mind) && mind.get_primary() == assigned_mind.get_primary()

/// Returns the brain that gets told when the job closes, or null if it is gone.
/datum/ai_api_job/proc/get_owner()
	RETURN_TYPE(/datum/ai_api_brain)
	var/datum/ai_api_brain/found = owner?.resolve()
	return QDELETED(found) ? null : found

/// Returns TRUE if the job was handed to a brain other than the one that owns it.
/datum/ai_api_job/proc/is_delegated()
	return assignee?.resolve() != owner?.resolve()

/// Returns TRUE while nobody has closed the job.
/datum/ai_api_job/proc/is_open()
	return status == AI_API_JOB_OPEN

/// Returns TRUE while the job is snoozed.
/datum/ai_api_job/proc/is_snoozed()
	return snoozed_until > world.time

/// Returns the objective the job was opened for, or null.
/datum/ai_api_job/proc/get_objective()
	return objective?.resolve()

/// Pauses the pings until the time, and moves the next ping after it.
/datum/ai_api_job/proc/snooze_until(wake_time)
	snoozed_until = wake_time
	next_ping = max(next_ping, wake_time + check_every)

/// Wakes the job so it pings after one check_every.
/datum/ai_api_job/proc/wake()
	snoozed_until = 0
	next_ping = world.time + check_every

/// Records progress: the pings start over.
/datum/ai_api_job/proc/note_progress(note)
	unanswered_pings = 0
	next_ping = world.time + check_every
	if(!length(note))
		return
	notes += note
	if(length(notes) > AI_API_JOB_MAX_NOTES)
		notes.Cut(1, 2)

/// Sets the steps and starts at the first one.
/datum/ai_api_job/proc/set_steps(list/new_steps)
	steps = new_steps
	current_step = length(steps) ? 1 : 0

/// Marks the current step done and moves to the next. Returns TRUE if there was a step to finish.
/datum/ai_api_job/proc/finish_step()
	if(!current_step)
		return FALSE
	current_step = current_step >= length(steps) ? 0 : current_step + 1
	return TRUE

/// Returns the minutes the job has been open, at least 1.
/datum/ai_api_job/proc/get_minutes_open()
	return max(1, round((world.time - opened_at) / (1 MINUTES)))

/// Returns "#J1".
/datum/ai_api_job/proc/get_tag()
	return "#[id]"

/// Returns the latest note, or "none yet".
/datum/ai_api_job/proc/get_last_note()
	return length(notes) ? notes[length(notes)] : "none yet"

/// Returns "step 2/3: text", or "" for a job without steps or with every step done.
/datum/ai_api_job/proc/get_step_text()
	if(!current_step)
		return ""
	return "step [current_step]/[length(steps)]: [steps[current_step]]"
