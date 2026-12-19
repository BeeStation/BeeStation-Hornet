/**
 * Takes an inline atmos device (pump, gate, valve, filter or mixer) off its line, or swaps it for a straight pipe.
 *
 * The device is found like the pipe trace tools do. The work uses the cyborg's wrench and RPD with the game's own rules and times
 * (see ai_api_cyborg_atmos_work.dm), so the pipenets really merge. preview says what would happen and changes nothing.
 */
/datum/ai_api_tool/awareness/engineering/pipe_device
	name = "cyborg_pipe_device"
	description = "Remove an adjacent pump, gate, valve, filter or mixer, or swap it for straight pipe. Preview first: says what changes. Needs wrench and RPD."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"

/datum/ai_api_tool/awareness/engineering/pipe_device/build_input_schema()
	return make_schema(list(
		"device" = text_property("Name, \"x,y\" or #handle of an adjacent pump, valve, filter or mixer.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"action" = choice_property("preview, remove or replace_with_pipe. Preview first.", AI_API_PIPE_DEVICE_ACTIONS),
		"contain" = list("type" = "boolean", "description" = "True once holofans hold the gas on the open tiles around it."),
	), list("device", "action"))

/datum/ai_api_tool/awareness/engineering/pipe_device/get_target_hint()
	return "It takes a [AI_API_PIPE_DEVICE_KINDS_TEXT]. Call cyborg_search with query \"pump\", \"valve\", \"filter\" or \"mixer\" for exact names."

/datum/ai_api_tool/awareness/engineering/pipe_device/is_target(atom/thing)
	return istype(thing, /obj/machinery/atmospherics/components)

/datum/ai_api_tool/awareness/engineering/pipe_device/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_viewer(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/action = get_choice_arg(input, "action", AI_API_PIPE_DEVICE_ACTIONS)
	if(!action)
		return error("action must be one of: [english_list(AI_API_PIPE_DEVICE_ACTIONS)]. Use preview first to see what a change would do.")
	var/contain = get_bool_arg(input, "contain", FALSE)
	if(isnull(contain))
		return error(describe_bool_arg_problem(input, "contain"))
	var/query = get_text_arg(input, "device", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "device", AI_API_AWARE_MAX_QUERY_LENGTH)] Name an adjacent device. [get_target_hint()]")
	var/found = resolve_target(borg, query)
	if(istext(found))
		return error(found)
	var/kind = ai_api_pipe_device_kind(found)
	if(!kind)
		var/atom/thing = found
		return error("[strip_html_simple(thing.name, AI_API_AWARE_MAX_QUERY_LENGTH)] is not something this tool takes out. [get_target_hint()]")
	var/obj/machinery/atmospherics/components/device = found
	var/blocker = ai_api_pipe_device_blocker(borg, device, kind, action, contain)
	if(action == AI_API_PIPE_DEVICE_ACTION_PREVIEW)
		return success(ai_api_pipe_device_preview_text(device, kind, contain, blocker))
	if(blocker)
		return error(blocker)
	return do_change(borg, device, kind, action, contain)

/// Does the change and returns the result: what was done and what it means.
/datum/ai_api_tool/awareness/engineering/pipe_device/proc/do_change(mob/living/silicon/robot/borg, obj/machinery/atmospherics/components/device, kind, action, contain)
	var/device_name = strip_html_simple(device.name, AI_API_AWARE_MAX_QUERY_LENGTH)
	var/turf/tile = get_turf(device)
	var/layer = device.piping_layer
	var/pipe_color = device.pipe_color
	var/join_dirs = ai_api_pipe_device_joined_dirs(device)
	var/before = ai_api_pipe_device_pressure_text(device, kind)
	var/release = ai_api_pipe_device_release_text(device, contain)
	var/dropped = ai_api_pipe_device_dropped_text(device, kind)
	var/remove_join = ai_api_pipe_device_join_text(device, kind, FALSE)
	var/replace_join = ai_api_pipe_device_join_text(device, kind, TRUE)
	contain = contain && ai_api_pipe_device_pressure_delta(device) > AI_API_PIPE_DEVICE_SAFE_DELTA
	if(!ai_api_cyborg_unwrench(borg, device, ai_api_cyborg_find_wrench(borg)))
		return error("The [device_name] is still in place: you were interrupted or something changed. Check it with cyborg_pipe_trace, then try again.")
	if(contain)
		contain = !!ai_api_start_gas_job(borg, list(tile))
	if(action == AI_API_PIPE_DEVICE_ACTION_REMOVE)
		return success("Removed the [device_name] ([kind]) at ([tile.x],[tile.y]); its fitting lies on the floor. Pressure before: [before]. [release] The two pipes are left open-ended: no flow between them, and no leak. Lay a pipe in the gap to rejoin them: [remove_join][contain ? get_watch_note() : ""]")
	var/obj/machinery/atmospherics/pipe/built = ai_api_cyborg_lay_pipe(borg, ai_api_cyborg_find_rpd(borg), tile, layer, pipe_color, join_dirs)
	if(!built)
		return error("Removed the [device_name], but the pipe could not be laid: something blocks the tile. Its fitting lies on the floor. Lay a straight pipe by hand with the RPD on layer [layer]. [release]")
	return success("Replaced the [device_name] ([kind]) at ([tile.x],[tile.y]) with a pipe on layer [layer]. Pressure before: [before]. [replace_join][dropped] [release] The pipenets finish merging within a few seconds: check with cyborg_pipe_trace.[contain ? get_watch_note() : ""]")

/// Returns the sentence about the gas check the cyborg now gets.
/datum/ai_api_tool/awareness/engineering/pipe_device/proc/get_watch_note()
	return " You were given a job to clear the gas: it pings you every [AI_API_GAS_JOB_CHECK_SECONDS] seconds with the air reading and closes itself when the air is clear. Meanwhile bring a portable scrubber onto the tile and turn it on; when the air is clear, take the holofans down and return the scrubber."
