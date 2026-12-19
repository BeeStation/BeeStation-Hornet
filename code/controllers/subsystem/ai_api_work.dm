/**
 * Runs the expensive jobs of the AI API a bounded chunk at a time (see /datum/ai_api_work), so a route search or a
 * big entity search can be queued, rate-limited per owner and spread over ticks instead of lagging the game.
 *
 * It works like the pathfinder subsystem: fire() copies the queue into currentrun when it is not resuming, then works
 * from the end of it, and hands the tick back with MC_TICK_CHECK. The next tick the MC resumes it with fire(TRUE).
 */
SUBSYSTEM_DEF(ai_api_work)
	name = "AI API Work"
	priority = FIRE_PRIORITY_NPC
	wait = 1
	ss_flags = SS_NO_INIT
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME
	/// Jobs that are waiting or running.
	var/list/datum/ai_api_work/queue = list()
	/// The jobs this run still has to give a turn to.
	var/list/datum/ai_api_work/currentrun = list()

/datum/controller/subsystem/ai_api_work/stat_entry(msg)
	msg = "Q:[length(queue)]"
	return ..()

/datum/controller/subsystem/ai_api_work/fire(resumed)
	if(!resumed)
		currentrun = queue.Copy()
	var/list/run = currentrun
	while(length(run))
		var/datum/ai_api_work/work = run[length(run)]
		if(!work.queued)
			run.len--
			continue
		if(QDELETED(work.owner))
			run.len--
			remove(work)
			work.cancel("The one that asked for this is gone.")
			continue
		if(step_safely(work))
			run.len--
			remove(work)
			work.finish()
		if(MC_TICK_CHECK)
			return

/// Runs one step of the job. Returns TRUE if the job is finished, or broke: the error is then in its error_text.
/datum/controller/subsystem/ai_api_work/proc/step_safely(datum/ai_api_work/work)
	try
		return work.run_step()
	catch(var/exception/failure)
		stack_trace("AI API work [work.type] failed: [failure]")
		work.error_text = "The work failed with an internal error."
		return TRUE

/// Takes the job off the queue.
/datum/controller/subsystem/ai_api_work/proc/remove(datum/ai_api_work/work)
	work.queued = FALSE
	queue -= work

/// Queues the job. Returns TRUE, or an error text saying what to do when the owner has too many jobs or the queue is full.
/datum/controller/subsystem/ai_api_work/proc/queue_work(datum/ai_api_work/work)
	if(length(queue) >= AI_API_WORK_MAX_QUEUE)
		return "The work queue is full: the station's computers are busy. Wait a few seconds and try again."
	if(count_for(work.owner) >= AI_API_WORK_MAX_PER_OWNER)
		return "You already have [AI_API_WORK_MAX_PER_OWNER] jobs queued: wait for your current ones, or cancel them (a new order replaces the old route)."
	work.queued = TRUE
	queue += work
	return TRUE

/// Returns how many jobs the owner has queued or running.
/datum/controller/subsystem/ai_api_work/proc/count_for(datum/owner)
	var/total = 0
	for(var/datum/ai_api_work/work as anything in queue)
		if(work.owner == owner)
			total++
	return total

/// Cancels one job. It is told its on_done unless silent.
/datum/controller/subsystem/ai_api_work/proc/cancel_work(datum/ai_api_work/work, silent = FALSE)
	if(!work?.queued)
		return
	remove(work)
	work.cancel("The work was cancelled.", silent)

/// Cancels every job of an owner: a brain detached, a cyborg died or took a new order. The jobs are told unless silent.
/datum/controller/subsystem/ai_api_work/proc/cancel_for(datum/owner, silent = FALSE)
	for(var/datum/ai_api_work/work as anything in queue.Copy())
		if(work.owner == owner)
			cancel_work(work, silent)

/// For tests: runs the job step by step until it is done or max_steps ran out, then finishes it. Returns TRUE if it was done.
/datum/controller/subsystem/ai_api_work/proc/run_to_completion(datum/ai_api_work/work, max_steps = AI_API_WORK_TEST_MAX_STEPS)
	for(var/step in 1 to max_steps)
		if(work.run_step())
			remove(work)
			work.finish()
			return TRUE
	return FALSE
