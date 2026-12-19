/**
 * What each agent is doing in the background, for the sidebar of the activity log window.
 *
 * get_active_items() returns a list of list("kind", "label", "detail", "ends_in"), where ends_in is the seconds left or null.
 * Each source adds its items through its own small proc. To list a new kind of thing, add one proc and one call.
 */

/// Returns what this agent has going on, as plain data. Text is untrusted: the window shows it as text only.
/datum/ai_api_brain/proc/get_active_items()
	var/list/items = list()
	add_work_items(items)
	add_reminder_items(items)
	return items

/// Returns one sidebar item. Text is cut to AI_API_ACTIVE_TEXT_MAX. ends_at is a world.time, or 0 for no end.
/proc/ai_api_make_active_item(kind, label, detail = "", ends_at = 0)
	return list(
		"kind" = kind,
		"label" = copytext("[label]", 1, AI_API_ACTIVE_TEXT_MAX),
		"detail" = copytext("[detail]", 1, AI_API_ACTIVE_TEXT_MAX),
		"ends_in" = ends_at ? max(0, CEILING((ends_at - world.time) / (1 SECONDS), 1)) : null,
	)

/// Background jobs of this agent: its own, and those it asked for through its body.
/datum/ai_api_brain/proc/add_work_items(list/items)
	for(var/datum/ai_api_work/work as anything in SSai_api_work.queue)
		if(work.owner == src || (pawn && work.owner == pawn))
			items += list(ai_api_make_active_item(AI_API_ACTIVE_KIND_WORK, work.get_activity_label(), "running"))

/// Reminders this agent set and that have not fired.
/datum/ai_api_brain/proc/add_reminder_items(list/items)
	for(var/list/reminder as anything in reminders)
		items += list(ai_api_make_active_item(AI_API_ACTIVE_KIND_REMINDER, reminder[AI_API_REMINDER_NOTE], "", reminder[AI_API_REMINDER_ENDS_AT]))

/// Reminders set and not yet fired, each list(note, world.time it fires). Absolute var path so the brain file does not need editing.
/datum/ai_api_brain/var/list/reminders = list()

/// Short name of the kind of job, for the sidebar.
/datum/ai_api_work/proc/get_activity_label()
	return "background job"

/datum/ai_api_work/entity_search/get_activity_label()
	return "search"

/datum/ai_api_work/cyborg_route/get_activity_label()
	return "route search"

/datum/ai_api_work/needs_scan/get_activity_label()
	return "needs scan"

/datum/ai_api_brain/silicon/get_active_items()
	. = ..()
	add_job_items(.)
	add_watch_items(.)
	add_trap_items(.)
	add_mission_items(.)

/// Open jobs this agent holds.
/datum/ai_api_brain/silicon/proc/add_job_items(list/items)
	if(!jobs)
		return
	for(var/datum/ai_api_job/job as anything in jobs.jobs)
		items += list(ai_api_make_active_item(AI_API_ACTIVE_KIND_JOB, "#[job.id] [job.goal]", job.get_progress_text()))

/// Watches this agent has set.
/datum/ai_api_brain/silicon/proc/add_watch_items(list/items)
	if(!watch_set)
		return
	for(var/datum/ai_api_watch/watch as anything in watch_set.watches)
		items += list(ai_api_make_active_item(AI_API_ACTIVE_KIND_WATCH, "#[watch.id] [watch.kind_name]", watch.label, watch.expires_at))

/// Traps this agent has armed.
/datum/ai_api_brain/silicon/proc/add_trap_items(list/items)
	for(var/datum/ai_api_trap/trap as anything in traps)
		items += list(ai_api_make_active_item(AI_API_ACTIVE_KIND_TRAP, "[trap.target_name] in [trap.area_name]", trap.state == AI_API_TRAP_WAITING ? "waiting for others to leave" : "armed", trap.expires_at))

/// Returns the step the job is on, for the sidebar.
/datum/ai_api_job/proc/get_progress_text()
	if(!length(steps))
		return done_when
	return "step [current_step] of [length(steps)]: [steps[clamp(current_step, 1, length(steps))]]"
