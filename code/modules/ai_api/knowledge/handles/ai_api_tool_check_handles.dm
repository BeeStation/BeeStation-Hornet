/// Reads the state of several things the brain has handles for, one short line each, to verify what was just set.
/datum/ai_api_tool/check_handles
	name = "check_handles"
	description = "Read state of things by \[#id] handles, one line each: on/off, settings, open/closed, bolted, power. Only things in view."
	/// Reads the state of each thing.
	var/datum/ai_api_handle_state/state_reader

/datum/ai_api_tool/check_handles/New()
	. = ..()
	state_reader = new

/datum/ai_api_tool/check_handles/Destroy()
	QDEL_NULL(state_reader)
	return ..()

/datum/ai_api_tool/check_handles/build_input_schema()
	var/list/handle_list = list("type" = "array", "items" = list("type" = "string"), "maxItems" = AI_API_HANDLE_MAX_BATCH, "description" = "Handles such as \"#12\".")
	return make_schema(list("handles" = handle_list), list("handles"))

/datum/ai_api_tool/check_handles/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/viewer = brain.pawn
	if(!istype(viewer))
		return error("You have no body that can see things, so there is nothing to check.")
	var/problem = viewer.ai_api_problem()
	if(problem)
		return error(problem)
	var/list/handles = input?["handles"]
	if(!islist(handles) || !length(handles))
		return error("handles must be a list of handles from your results, such as \"#12\". Search with look or search_view to get handles.")
	var/datum/ai_api_handle_table/table = brain.get_handles()
	var/datum/ai_api_scan/scan = viewer.ai_api_new_scan()
	var/list/lines = list()
	for(var/i in 1 to min(length(handles), AI_API_HANDLE_MAX_BATCH))
		lines += describe_handle(viewer, table, scan, handles[i])
	if(length(handles) > AI_API_HANDLE_MAX_BATCH)
		lines += "...[length(handles) - AI_API_HANDLE_MAX_BATCH] more were not checked: at most [AI_API_HANDLE_MAX_BATCH] per call."
	return success(lines.Join("\n"))

/// Returns the line for one handle: its thing, where, and its state, or why it cannot be read.
/datum/ai_api_tool/check_handles/proc/describe_handle(mob/living/silicon/viewer, datum/ai_api_handle_table/table, datum/ai_api_scan/scan, id)
	if(!ai_api_looks_like_handle(id))
		return "[echo_text(id)]: not a handle (they look like \"#12\")."
	var/atom/thing = table.resolve(id)
	if(!thing)
		return "[id]: gone. Search again for a new handle."
	var/turf/place = get_turf(thing)
	var/where = place ? " ([place.x],[place.y])" : ""
	if(!place || !scan.can_see_turf(viewer, place))
		return "[id] [thing.name][where]: out of view, so it cannot be read. Move closer or look from a camera that covers it."
	return copytext("[id] [thing.name][where]: [state_reader.describe(viewer, thing)]", 1, AI_API_HANDLE_MAX_LINE_LENGTH + 1)
