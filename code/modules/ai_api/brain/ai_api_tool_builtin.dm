// Tools every brain has.

/// Lets the model ask for its history to be summarised.
/datum/ai_api_tool/compact_history
	name = "compact_history"
	description = "Summarise old history to free memory, after this turn. Use when finished business piles up."

/datum/ai_api_tool/compact_history/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	brain.request_compaction()
	return success("Compaction scheduled.")

/// Lets the model wake itself up later, since it otherwise only acts when something happens.
/datum/ai_api_tool/set_reminder
	name = "set_reminder"
	description = "Wake yourself later: the note arrives as an event after the delay."

/datum/ai_api_tool/set_reminder/build_input_schema()
	return make_schema(list(
		"seconds" = number_property("Delay in seconds.", AI_API_MIN_REMINDER_SECONDS, AI_API_MAX_REMINDER_SECONDS),
		"note" = text_property("Note to yourself.", AI_API_MAX_REMINDER_NOTE_LENGTH),
	), list("seconds", "note"))

/datum/ai_api_tool/set_reminder/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/seconds = get_number_arg(input, "seconds", AI_API_MIN_REMINDER_SECONDS, AI_API_MAX_REMINDER_SECONDS)
	if(isnull(seconds))
		return error("Reminder not set: [describe_number_arg_problem(input, "seconds", AI_API_MIN_REMINDER_SECONDS, AI_API_MAX_REMINDER_SECONDS)]")
	var/note = get_text_arg(input, "note", AI_API_MAX_REMINDER_NOTE_LENGTH)
	if(!note)
		return error("Reminder not set: [describe_text_arg_problem(input, "note", AI_API_MAX_REMINDER_NOTE_LENGTH)]")
	if(brain.active_reminders >= AI_API_MAX_REMINDERS)
		return error("You already have [AI_API_MAX_REMINDERS] reminders pending, which is the most allowed. Wait for one to fire, then set this one again.")
	brain.active_reminders++
	var/list/reminder = list(note, world.time + seconds SECONDS)
	brain.reminders += list(reminder)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_fire_reminder), WEAKREF(brain), note, reminder), seconds SECONDS)
	return success("Reminder set for [seconds] seconds from now.")

/// Timer callback for set_reminder. The brain may be gone by then.
/proc/ai_api_fire_reminder(datum/weakref/brain_ref, note, list/reminder)
	var/datum/ai_api_brain/brain = brain_ref.resolve()
	if(QDELETED(brain))
		return
	brain.active_reminders = max(brain.active_reminders - 1, 0)
	brain.reminders -= list(reminder)
	brain.queue_event(AI_API_EVENT_REMINDER, "Reminder you set: [note]")
