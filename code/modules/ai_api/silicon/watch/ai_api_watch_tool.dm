/// Returns the kinds of watch as an assoc list of the name the model uses to the type. Built once from the subtypes, so a new kind needs no registration.
/proc/ai_api_watch_kinds()
	var/static/list/kinds
	if(kinds)
		return kinds
	kinds = list()
	for(var/watch_type in subtypesof(/datum/ai_api_watch))
		var/datum/ai_api_watch/sample = watch_type
		var/sample_name = initial(sample.kind_name)
		if(sample_name)
			kinds[sample_name] = watch_type
	return kinds

/**
 * Lets the AI or a cyborg ask to be woken when something happens, instead of polling or setting reminders.
 * The kinds live in ai_api_watch_person.dm, ai_api_watch_place.dm and ai_api_watch_door.dm.
 */
/datum/ai_api_tool/watch
	name = "watch"
	description = "Get one event when something happens, instead of polling or reminders. start, list or cancel a watch. Max 10, up to 30 min. Kinds: see skill ai_watching."

/datum/ai_api_tool/watch/build_input_schema()
	return make_schema(list(
		"action" = choice_property("Start a watch, list yours, or cancel one by id.", AI_API_WATCH_ACTIONS),
		"kind" = choice_property("What to watch for (start).", assoc_to_keys(ai_api_watch_kinds())),
		"target" = text_property("Person name or #handle, a device #handle, or phrases, as the kind needs.", AI_API_WATCH_MAX_TARGET_LENGTH),
		"area" = text_property("Area name, for the kinds that watch a place.", AI_API_WATCH_MAX_TARGET_LENGTH),
		"minutes" = number_property("How long it lasts. Default [AI_API_WATCH_DEFAULT_MINUTES], max [AI_API_WATCH_MAX_MINUTES].", 1, AI_API_WATCH_MAX_MINUTES),
		"threshold" = number_property("Health % (-100 up), pressure kPa, gas %, APC charge % or SM reading to cross.", AI_API_WATCH_MIN_HEALTH_THRESHOLD, AI_API_WATCH_MAX_THRESHOLD),
		"above" = list("type" = "boolean", "description" = "area_air: fire when the value rises above threshold, not falls below."),
		"gas" = choice_property("area_air: watch this gas's share in percent, not pressure.", AI_API_WATCH_GASES),
		"except_silicons" = list("type" = "boolean", "description" = "area_entered: ignore silicons."),
		"channel" = text_property("radio_phrase: only lines on this radio channel.", AI_API_WATCH_MAX_TARGET_LENGTH),
		"metric" = choice_property("supermatter_threshold: what to read.", AI_API_WATCH_SM_METRICS),
		"recover" = list("type" = "boolean", "description" = "person_down: fire when they get up, not when they go down."),
		"item" = choice_property("item_carried: the kind of item to look for.", assoc_to_keys(ai_api_watch_item_kinds())),
		"id" = number_property("Watch id to cancel.", 1, AI_API_WATCH_MAX_ID),
	), list("action"))

/datum/ai_api_tool/watch/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_brain/silicon/silicon_brain = brain
	if(!istype(silicon_brain) || !silicon_brain.pawn)
		return error("You have no body to watch from.")
	switch(get_choice_arg(input, "action", AI_API_WATCH_ACTIONS))
		if("start")
			return start_watch(silicon_brain, input)
		if("list")
			return list_watches(silicon_brain)
		if("cancel")
			return cancel_watch(silicon_brain, input)
	return error("action must be start, list or cancel, not [echo_text(input?["action"])].")

/// Starts a watch of the kind the input names.
/datum/ai_api_tool/watch/proc/start_watch(datum/ai_api_brain/silicon/brain, list/input)
	var/list/kinds = ai_api_watch_kinds()
	var/kind = get_choice_arg(input, "kind", assoc_to_keys(kinds))
	if(!kind)
		return error("kind is missing or unknown. Use one of: [english_list(assoc_to_keys(kinds))]. Skill ai_watching says when to use each.")
	var/minutes = isnull(input["minutes"]) ? AI_API_WATCH_DEFAULT_MINUTES : get_number_arg(input, "minutes", 1, AI_API_WATCH_MAX_MINUTES)
	if(isnull(minutes))
		return error("Watch not started: [describe_number_arg_problem(input, "minutes", 1, AI_API_WATCH_MAX_MINUTES)]")
	var/datum/ai_api_watch_set/watch_set = brain.get_watches()
	if(length(watch_set.watches) >= AI_API_WATCH_MAX)
		return error("You already have [AI_API_WATCH_MAX] watches, the most allowed. Cancel one with action cancel and its id. [watch_set.get_state_line()]")
	var/watch_type = kinds[kind]
	var/datum/ai_api_watch/watch = new watch_type()
	watch.watch_set = watch_set
	var/problem = watch.setup(src, input)
	if(problem)
		var/help = watch.help
		qdel(watch)
		return error("Watch not started: [problem] Usage for [kind]: [help]")
	var/id = watch_set.add(watch, round(minutes))
	return success("Watch #[id] started: [kind] [watch.label], [round(minutes)] minutes. You get one event when it happens, so do not poll or set a reminder for it.")

/// Lists the watches.
/datum/ai_api_tool/watch/proc/list_watches(datum/ai_api_brain/silicon/brain)
	var/state_line = brain.get_watch_section()
	return success(state_line || "You have no watches. Start one with action start.")

/// Cancels the watch with the given id.
/datum/ai_api_tool/watch/proc/cancel_watch(datum/ai_api_brain/silicon/brain, list/input)
	var/id = get_number_arg(input, "id", 1, AI_API_WATCH_MAX_ID)
	if(isnull(id))
		return error("Nothing cancelled: [describe_number_arg_problem(input, "id", 1, AI_API_WATCH_MAX_ID)] Use action list to see the ids.")
	var/datum/ai_api_watch/watch = brain.watch_set?.find(id)
	if(!watch)
		return error("You have no watch #[id]. [brain.get_watch_section() || "You have no watches."]")
	brain.watch_set.remove(watch)
	return success("Watch #[id] cancelled.")
