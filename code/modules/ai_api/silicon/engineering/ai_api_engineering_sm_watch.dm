/**
 * Watches one supermatter checklist for the brain, so the model does not have to poll it.
 *
 * Every AI_API_SM_WATCH_INTERVAL the watch runs the checklist again. When a step changes status it queues one event
 * on the brain. It ends when every step is DONE, after AI_API_SM_WATCH_DURATION, or when the brain or crystal is gone.
 * A brain has at most one watch: starting another replaces it.
 */
/datum/ai_api_brain/var/datum/ai_api_sm_watch/sm_watch

/datum/ai_api_sm_watch
	/// The brain that gets the events, weakly held so the watch never keeps it alive.
	var/datum/weakref/brain_ref
	/// The crystal whose engine is checked.
	var/datum/weakref/crystal_ref
	/// Whether the fixes of the checker name cyborg tools. Only the step names and statuses are used here.
	var/for_cyborg = FALSE
	/// The status of each step the last time it was checked, as an assoc list of step name to status.
	var/list/statuses = list()
	/// world.time after which the watch ends.
	var/ends_at
	/// The pending timer of the next check.
	var/timer_id

/datum/ai_api_sm_watch/New(datum/ai_api_brain/brain, obj/machinery/power/supermatter_crystal/crystal, for_cyborg = FALSE)
	brain_ref = WEAKREF(brain)
	crystal_ref = WEAKREF(crystal)
	src.for_cyborg = for_cyborg
	ends_at = world.time + AI_API_SM_WATCH_DURATION
	statuses = read_statuses(crystal)

/datum/ai_api_sm_watch/Destroy()
	deltimer(timer_id)
	return ..()

/// Starts the watch on the brain, replacing and stopping its previous one.
/datum/ai_api_sm_watch/proc/start(datum/ai_api_brain/brain)
	brain.sm_watch?.stop()
	brain.sm_watch = src
	schedule()

/// Returns the brain that hears this watch's events: the front desk when the planner started the watch, otherwise the brain itself. The front desk acts on checklist changes and escalates the real decisions.
/datum/ai_api_sm_watch/proc/get_listener(datum/ai_api_brain/brain)
	RETURN_TYPE(/datum/ai_api_brain)
	var/datum/ai_api_brain/ai/ai_brain = brain
	return istype(ai_brain) ? ai_brain.get_primary() : brain

/// Ends the watch and releases it from its brain.
/datum/ai_api_sm_watch/proc/stop()
	var/datum/ai_api_brain/brain = brain_ref?.resolve()
	if(brain?.sm_watch == src)
		brain.sm_watch = null
	qdel(src)

/// Plans the next check.
/datum/ai_api_sm_watch/proc/schedule()
	timer_id = addtimer(CALLBACK(src, PROC_REF(tick)), AI_API_SM_WATCH_INTERVAL, TIMER_STOPPABLE)

/// Runs one check: reports what changed and plans the next one, or ends the watch.
/datum/ai_api_sm_watch/proc/tick()
	timer_id = null
	var/datum/ai_api_brain/brain = brain_ref?.resolve()
	var/obj/machinery/power/supermatter_crystal/crystal = crystal_ref?.resolve()
	if(!brain || !brain.is_attached() || QDELETED(crystal))
		stop()
		return
	var/done = check(brain, crystal)
	if(done)
		stop()
		return
	if(world.time >= ends_at)
		get_listener(brain).queue_event(AI_API_EVENT_SYSTEM, "The supermatter checklist watch ended after [DisplayTimeText(AI_API_SM_WATCH_DURATION)]. Call supermatter_checklist with watch true to start it again.")
		stop()
		return
	schedule()

/**
 * Compares the checklist with the last one and queues one event on the brain if any step changed.
 *
 * Returns whether every step is DONE now.
 */
/datum/ai_api_sm_watch/proc/check(datum/ai_api_brain/brain, obj/machinery/power/supermatter_crystal/crystal)
	var/list/current = read_statuses(crystal)
	var/list/changes = list()
	var/done = 0
	for(var/step_number in 1 to length(current))
		var/step_name = current[step_number]
		if(current[step_name] == AI_API_SM_DONE)
			done++
		if(statuses[step_name] == current[step_name] || length(changes) >= AI_API_SM_WATCH_MAX_LISTED)
			continue
		changes += "step [step_number] [step_name] now [current[step_name]]"
	statuses = current
	if(length(changes))
		get_listener(brain).queue_event_with_priority(AI_API_EVENT_SYSTEM, "Supermatter checklist changed: [changes.Join(", ")]; [done]/[length(current)] done.", AI_API_PRIORITY_LOW)
	return done == length(current)

/// Returns the step names, in order, each as a key of the status of that step.
/datum/ai_api_sm_watch/proc/read_statuses(obj/machinery/power/supermatter_crystal/crystal)
	var/datum/ai_api_sm_engine/engine = new(crystal)
	var/datum/ai_api_sm_checker/checker = new(engine, for_cyborg)
	var/list/result = list()
	for(var/datum/ai_api_sm_step/step as anything in checker.run_checks())
		result += step.name
		result[step.name] = step.status
	return result
