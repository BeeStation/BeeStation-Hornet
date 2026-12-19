/**
 * Lists the vents and scrubbers on a pipe network, which pipe_trace and pipe_network only count.
 *
 * Takes any device or pipe on the network, and a port for a device with several. One line per vent, nearest first.
 */
/datum/ai_api_tool/awareness/engineering/pipe_trace/vents
	name = "pipe_vents"
	description = "List vents and scrubbers on a pipe network: handle, (x,y), area, state, nearest first. Give a device or pipe on it. Area filter, paged."

/datum/ai_api_tool/awareness/engineering/pipe_trace/vents/build_input_schema()
	return make_schema(list(
		"target" = text_property("Name, \"x,y\" or #handle of a device or pipe on the network.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"port" = text_property("Port whose network to list: input, output, or its number.", AI_API_NET_MAX_PORT_LENGTH),
		"area" = text_property("Only vents in areas whose name contains this.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"page" = number_property("Page, from 1.", 1, 50),
	), list("target"))

/datum/ai_api_tool/awareness/engineering/pipe_trace/vents/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/viewer = get_ready_viewer(brain)
	if(istype(viewer, /datum/ai_api_tool_result))
		return viewer
	var/query = get_text_arg(input, "target", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("No target was given. Set target to a pipe or device on the network, by name, \"x,y\" or handle. [get_target_hint()]")
	var/found = resolve_target(viewer, query)
	if(istext(found))
		return error(found)
	var/port = get_port_arg(found, input)
	if(istext(port))
		return error(port)
	return describe_vents(found, viewer, port, get_text_arg(input, "area", AI_API_AWARE_MAX_QUERY_LENGTH), get_number_arg(input, "page", 1, 50) || 1)

/// Returns one page of the vents and scrubbers on the network of the thing (the one on the port of a device, if given), or an error.
/datum/ai_api_tool/awareness/engineering/pipe_trace/vents/proc/describe_vents(atom/found, mob/viewer, port, area_filter, page)
	var/list/networks = get_target_networks(found, port)
	if(!length(networks))
		return error("[found] is not on a pipe network. Name a connected pipe or device, or give another \"x,y\".")
	var/list/vents = get_vents(networks, found, area_filter)
	if(!length(vents))
		return error("No vents or scrubbers[area_filter ? " in an area matching \"[area_filter]\"" : ""] on this network. Leave area out, or trace another port with port.")
	var/list/lines = list()
	for(var/obj/machinery/atmospherics/components/unary/vent as anything in vents)
		lines += "[name_with_handle(viewer, vent)] ([vent.x],[vent.y]) [get_area_name(vent, TRUE) || "unknown"]: [describe_settings(vent)]"
	return success(page_text(lines, page))

/// Returns the pipe networks of a thing: the one on the port of a device, all of a device's if no port, or the one of a pipe or metered pipe.
/datum/ai_api_tool/awareness/engineering/pipe_trace/vents/proc/get_target_networks(atom/thing, port)
	var/list/networks = list()
	if(istype(thing, /obj/machinery/atmospherics/components))
		var/obj/machinery/atmospherics/components/device = thing
		for(var/i in 1 to device.device_type)
			if(device.parents[i] && (!port || port == i))
				networks |= device.parents[i]
	else if(istype(thing, /obj/machinery/atmospherics/pipe))
		var/obj/machinery/atmospherics/pipe/pipe = thing
		if(pipe.parent)
			networks += pipe.parent
	else if(istype(thing, /obj/machinery/meter))
		var/obj/machinery/meter/meter = thing
		var/obj/machinery/atmospherics/pipe/metered = meter.target
		if(metered?.parent)
			networks += metered.parent
	return networks

/// Returns the vents and scrubbers of the networks, nearest to the origin first, only those in areas matching the filter if one is given.
/datum/ai_api_tool/awareness/engineering/pipe_trace/vents/proc/get_vents(list/networks, atom/origin, area_filter)
	var/list/by_distance = list()
	for(var/datum/pipenet/network as anything in networks)
		for(var/obj/machinery/atmospherics/components/device as anything in network.other_atmos_machines)
			if(!is_vent(device))
				continue
			if(area_filter && !findtext(get_area_name(device, TRUE), area_filter))
				continue
			by_distance[device] = origin.z == device.z ? get_dist(origin, device) : INFINITY
	return length(by_distance) ? sortTim(by_distance, GLOBAL_PROC_REF(cmp_numeric_asc), TRUE) : list()
