/**
 * The watches of one brain, and the one timer all brains share to check the watches that cannot listen to a signal.
 * The timer only runs while some brain has a watch.
 */
GLOBAL_LIST_EMPTY(ai_api_watch_sets)
/// Id of the shared timer, or null while it is stopped.
GLOBAL_VAR(ai_api_watch_timer)
/// Passes of the shared timer so far.
GLOBAL_VAR_INIT(ai_api_watch_passes, 0)

/datum/ai_api_watch_set
	/// The brain whose watches these are.
	var/datum/ai_api_brain/silicon/brain
	/// The active watches, oldest first.
	var/list/datum/ai_api_watch/watches = list()
	/// Id of the next watch.
	var/next_id = 1

/datum/ai_api_watch_set/New(datum/ai_api_brain/silicon/brain)
	. = ..()
	src.brain = brain

/datum/ai_api_watch_set/Destroy()
	clear()
	brain = null
	return ..()

/// Adds a watch that lasts the given minutes and returns its id. The caller has checked there is room.
/datum/ai_api_watch_set/proc/add(datum/ai_api_watch/watch, minutes)
	watch.id = next_id++
	watch.watch_set = src
	watch.expires_at = world.time + minutes MINUTES
	watches += watch
	GLOB.ai_api_watch_sets |= src
	if(!GLOB.ai_api_watch_timer)
		GLOB.ai_api_watch_timer = addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_watch_pass)), AI_API_WATCH_TICK, TIMER_LOOP | TIMER_STOPPABLE)
	return watch.id

/// Returns the watch with that id, or null.
/datum/ai_api_watch_set/proc/find(id)
	RETURN_TYPE(/datum/ai_api_watch)
	for(var/datum/ai_api_watch/watch as anything in watches)
		if(watch.id == id)
			return watch
	return null

/// Removes a watch without telling the brain.
/datum/ai_api_watch_set/proc/remove(datum/ai_api_watch/watch)
	watches -= watch
	qdel(watch)
	if(!length(watches))
		GLOB.ai_api_watch_sets -= src
		if(!length(GLOB.ai_api_watch_sets))
			deltimer(GLOB.ai_api_watch_timer)
			GLOB.ai_api_watch_timer = null

/// Removes every watch.
/datum/ai_api_watch_set/proc/clear()
	for(var/datum/ai_api_watch/watch as anything in watches.Copy())
		remove(watch)

/// Tells the brain what happened and, unless the watch repeats, ends it. An urgent watch wakes the brain at once; priority overrides that for one event.
/datum/ai_api_watch_set/proc/report(datum/ai_api_watch/watch, text, priority)
	if(!QDELETED(brain))
		var/event_text = "Watch #[watch.id] [watch.kind_name] ([watch.label]): [text][watch.repeating ? " This watch stays on." : ""][watch.note ? " Your note: [watch.note]" : ""]"
		priority = priority || (watch.urgent ? AI_API_PRIORITY_URGENT : null)
		if(priority)
			brain.queue_event_with_priority(AI_API_EVENT_WATCH, event_text, priority)
		else
			brain.queue_event(AI_API_EVENT_WATCH, event_text)
	if(!watch.repeating)
		remove(watch)

/// Tells the brain the watch ended and removes it, whether it repeats or not.
/datum/ai_api_watch_set/proc/end(datum/ai_api_watch/watch, text)
	if(!QDELETED(brain))
		brain.queue_event(AI_API_EVENT_WATCH, "Watch #[watch.id] [watch.kind_name]: [text]")
	remove(watch)

/// One pass of the shared timer for this set: drops watches that ran out, checks the others that are due.
/datum/ai_api_watch_set/proc/run_pass(pass_number)
	if(QDELETED(brain) || !brain.is_attached())
		clear()
		return
	for(var/datum/ai_api_watch/watch as anything in watches.Copy())
		if(world.time >= watch.expires_at)
			remove(watch)
		else if(watch.check_every && !(pass_number % watch.check_every))
			watch.check()

/// Returns the state line: "Watching: #3 person_seen Name (8m left); ...", or "" with no watches.
/datum/ai_api_watch_set/proc/get_state_line()
	if(!length(watches))
		return ""
	var/list/parts = list()
	for(var/datum/ai_api_watch/watch as anything in watches)
		var/minutes_left = max(1, round((watch.expires_at - world.time) / (1 MINUTES)))
		parts += "#[watch.id] [watch.kind_name] [watch.label] ([minutes_left]m left)"
	return "Watching: [parts.Join("; ")]"

/// The body of the shared timer.
/proc/ai_api_watch_pass()
	GLOB.ai_api_watch_passes++
	for(var/datum/ai_api_watch_set/watch_set as anything in GLOB.ai_api_watch_sets.Copy())
		watch_set.run_pass(GLOB.ai_api_watch_passes)

/// The watches of the brain. Absolute var path so the brain file does not need editing. Made on first use.
/datum/ai_api_brain/silicon/var/datum/ai_api_watch_set/watch_set

/// Returns the watches of this brain, making the set on first use.
/datum/ai_api_brain/silicon/proc/get_watches()
	RETURN_TYPE(/datum/ai_api_watch_set)
	if(!watch_set)
		watch_set = new(src)
	return watch_set

/// Returns the state line of the watches for the context block, or "" if there are none. Add it to get_context_sections().
/datum/ai_api_brain/silicon/proc/get_watch_section()
	return watch_set?.get_state_line() || ""

/datum/ai_api_brain/silicon/detach(reason)
	watch_set?.clear()
	reflex_set?.unbind()
	return ..()

/datum/ai_api_brain/silicon/Destroy()
	QDEL_NULL(watch_set)
	QDEL_NULL(reflex_set)
	return ..()
