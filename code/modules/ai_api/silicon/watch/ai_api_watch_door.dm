// Watches about one device, named by the #handle a tool showed.

/// Fires each time an airlock opens or its bolts change.
/datum/ai_api_watch/door
	kind_name = "door_opened"
	help = "target = an airlock's #handle (from look or search_view). An event when it opens or its bolts change (not more than one per 10 s)."
	repeating = TRUE

/datum/ai_api_watch/door/setup(datum/ai_api_tool/watch/tool, list/input)
	var/query = tool.get_text_arg(input, "target", AI_API_WATCH_MAX_TARGET_LENGTH)
	if(!query)
		return tool.describe_text_arg_problem(input, "target", AI_API_WATCH_MAX_TARGET_LENGTH)
	if(!ai_api_looks_like_handle(query))
		return "[tool.echo_text(query)] is not a handle. Give the #handle of the airlock."
	var/found = tool.lookup_handle(get_viewer(), query)
	if(istext(found))
		return found
	if(!istype(found, /obj/machinery/door/airlock))
		return "[tool.echo_text(query)] is not an airlock."
	set_target(found)
	label = name_of(found)
	RegisterSignal(found, COMSIG_AIRLOCK_OPEN, PROC_REF(on_open))
	RegisterSignal(found, COMSIG_AIRLOCK_SET_BOLT, PROC_REF(on_bolt))
	return null

/datum/ai_api_watch/door/teardown()
	if(target)
		UnregisterSignal(target, list(COMSIG_AIRLOCK_OPEN, COMSIG_AIRLOCK_SET_BOLT))
	return ..()

/datum/ai_api_watch/door/proc/on_open(datum/source, forced)
	SIGNAL_HANDLER
	fire("[label] opened[forced ? " by force" : ""] at [ai_api_coord_text(target)].")

/datum/ai_api_watch/door/proc/on_bolt(datum/source, should_bolt)
	SIGNAL_HANDLER
	fire("[label] bolts [should_bolt ? "dropped" : "raised"] at [ai_api_coord_text(target)].")
