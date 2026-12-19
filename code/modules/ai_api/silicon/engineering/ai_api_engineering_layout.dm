/**
 * Says where the pipes of a network physically run, so a break in a loop can be found.
 *
 * Straight runs as start->end with a direction, the devices on the network by handle, and every open end: a pipe that points
 * somewhere nothing connects. Takes any device or pipe, and a port for a device with several. Only tiles the viewer sees are followed.
 */
/datum/ai_api_tool/awareness/engineering/pipe_trace/layout
	name = "pipe_layout"
	description = "Show where a pipe network runs: straight runs as (x,y)->(x,y) direction, devices by handle, and OPEN ENDs where a pipe goes nowhere (a break)."

/datum/ai_api_tool/awareness/engineering/pipe_trace/layout/build_input_schema()
	return make_schema(list(
		"target" = text_property("Name, \"x,y\" or #handle of a device or pipe on the network.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"port" = text_property("Port whose network to show: input, output, or its number.", AI_API_NET_MAX_PORT_LENGTH),
		"page" = number_property("Page, from 1.", 1, 50),
	), list("target"))

/datum/ai_api_tool/awareness/engineering/pipe_trace/layout/execute(datum/ai_api_brain/brain, list/input)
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
	return describe_layout(found, viewer, port, get_number_arg(input, "page", 1, 50) || 1)

/// Returns the layout of the network of the thing (the one on the port of a device, if given) as pages of text.
/datum/ai_api_tool/awareness/engineering/pipe_trace/layout/proc/describe_layout(atom/thing, mob/living/silicon/viewer, port, page)
	var/datum/ai_api_pipe_layout/layout = new(viewer, src)
	var/list/direct = list()
	layout.walk_from(get_start_machines(thing, port, layout, direct))
	if(!length(layout.links) && !length(layout.open_ends) && !length(direct))
		return error("[thing.name] has no pipes on this network to lay out. Name a connected pipe or device, or give another port.")
	var/list/lines = list("[thing.name][port ? " [get_port_role(thing, port)]" : ""]: [length(layout.pipes)] pipes, [length(layout.open_ends)] open ends[layout.truncated ? ", layout cut short at [AI_API_LAYOUT_MAX_PIPES] pipes" : ""].")
	lines += direct
	lines += describe_open_ends(layout)
	lines += describe_view_edges(layout)
	if(length(layout.links))
		lines += describe_runs(layout)
		lines += describe_devices(layout, viewer)
	return success(page_text(lines, page))

/// Returns the machines to start walking from: the pipe itself, or the nodes of the device's ports. Notes unconnected ports and devices joined directly.
/datum/ai_api_tool/awareness/engineering/pipe_trace/layout/proc/get_start_machines(atom/thing, port, datum/ai_api_pipe_layout/layout, list/direct)
	if(istype(thing, /obj/machinery/atmospherics/pipe))
		return list(thing)
	if(istype(thing, /obj/machinery/meter))
		var/obj/machinery/meter/meter = thing
		return list(meter.target)
	var/obj/machinery/atmospherics/components/device = thing
	var/list/starts = list()
	for(var/i in 1 to device.device_type)
		if(port && port != i)
			continue
		layout.note_device_port(device, i)
		var/obj/machinery/atmospherics/node = device.nodes[i]
		starts += node
		if(istype(node, /obj/machinery/atmospherics/components))
			direct += "[get_port_role(device, i)] joins [name_with_handle(layout.viewer, node)] at ([node.x],[node.y]) with no pipe between."
	return starts

/// Returns the lines for the open ends, the breaks and unconnected ends, which come first.
/datum/ai_api_tool/awareness/engineering/pipe_trace/layout/proc/describe_open_ends(datum/ai_api_pipe_layout/layout)
	var/list/lines = list()
	for(var/list/end as anything in layout.open_ends)
		var/turf/tile = end[1]
		var/direction = end[2]
		var/obj/machinery/atmospherics/beyond = end[3]
		var/text = "OPEN END at ([tile.x],[tile.y]) facing [dir2text(direction)]: "
		text += beyond ? "[beyond.name] is next to it but does not connect (wrong layer or direction)." : "nothing connected."
		lines += text
	return lines

/// Returns the lines for the places the walk stopped because the viewer cannot see further.
/datum/ai_api_tool/awareness/engineering/pipe_trace/layout/proc/describe_view_edges(datum/ai_api_pipe_layout/layout)
	var/list/lines = list()
	for(var/list/edge as anything in layout.out_of_view)
		var/turf/tile = edge[1]
		lines += "Out of view past ([tile.x],[tile.y]) heading [dir2text(edge[2])]: the pipe goes on where nothing sees it."
	return lines

/// Returns the lines for the runs, one per straight stretch, with the branches named.
/datum/ai_api_tool/awareness/engineering/pipe_trace/layout/proc/describe_runs(datum/ai_api_pipe_layout/layout)
	var/list/lines = list()
	for(var/list/stretch as anything in layout.get_runs())
		var/turf/start = stretch[1]
		var/turf/end = stretch[2]
		var/direction = dir2text(stretch[3])
		if(!ISSTUB(layout.links[start] & (layout.links[start] - 1)))
			lines += "branch at ([start.x],[start.y]) [direction] to ([end.x],[end.y])"
		else
			lines += "([start.x],[start.y])->([end.x],[end.y]) [direction]"
	return lines

/// Returns the line that names the devices the runs end at, by handle, nearest tile first as found.
/datum/ai_api_tool/awareness/engineering/pipe_trace/layout/proc/describe_devices(datum/ai_api_pipe_layout/layout, mob/viewer)
	var/list/names = list()
	for(var/turf/tile as anything in layout.terminals)
		for(var/obj/machinery/atmospherics/device as anything in layout.terminals[tile])
			names += "[name_with_handle(viewer, device)] ([tile.x],[tile.y])"
	if(!length(names))
		return list()
	if(length(names) > AI_API_LAYOUT_MAX_DEVICES)
		names.len = AI_API_LAYOUT_MAX_DEVICES
		names += "and more"
	return list("Devices: [names.Join("; ")]")
