/**
 * Says what a visible atmos device connects to.
 *
 * For each port of the device, the pipe network on it: its gas, and the named devices on that network
 * with their settings and where their other ports lead, nearest first. Vents and scrubbers are only counted (see pipe_vents).
 * A network is the pipe network datum (/datum/pipenet) the game itself uses.
 */
/datum/ai_api_tool/awareness/engineering/pipe_trace
	name = "pipe_trace"
	description = "Trace an atmos device: per port, its pipe network and devices on it with settings and linked networks. port follows one network."
	/// Name of this tool as the model calls it, for the hint on following a link.
	var/trace_name = "pipe_trace"
	/// Name of the tool that lists the vents and scrubbers of a network.
	var/vents_name = "pipe_vents"

/datum/ai_api_tool/awareness/engineering/pipe_trace/build_input_schema()
	return make_schema(list(
		"target" = text_property("Name, \"x,y\" or #handle of a visible pipe or atmos device.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"port" = text_property("Port to trace only: input, output, side, or its number.", AI_API_NET_MAX_PORT_LENGTH),
	), list("target"))

/datum/ai_api_tool/awareness/engineering/pipe_trace/get_target_hint()
	return "Call search_view with query \"pump\", \"pipe\", \"vent\" or \"valve\" for exact names."

/datum/ai_api_tool/awareness/engineering/pipe_trace/is_target(atom/thing)
	return istype(thing, /obj/machinery/atmospherics/components) || istype(thing, /obj/machinery/atmospherics/pipe) || istype(thing, /obj/machinery/meter)

/datum/ai_api_tool/awareness/engineering/pipe_trace/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/viewer = get_ready_viewer(brain)
	if(istype(viewer, /datum/ai_api_tool_result))
		return viewer
	var/query = get_text_arg(input, "target", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("No target was given. Set target to the name of a visible pump, valve, vent, pipe or other atmos device. [get_target_hint()]")
	var/found = resolve_target(viewer, query)
	if(istext(found))
		return error(found)
	var/port = get_port_arg(found, input)
	if(istext(port))
		return error(port)
	return trace(found, viewer, port)

/// Returns the port number the input names for the thing, null if it names none, or text for an error. A name is matched against the roles of the ports.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/get_port_arg(atom/thing, list/input)
	var/value = input?["port"]
	if(isnum(value))
		value = "[value]"
	if(!istext(value) || !length(trim(value)))
		return null
	value = LOWER_TEXT(trim(value))
	var/obj/machinery/atmospherics/components/device = thing
	if(!istype(device))
		return "[thing.name] is a pipe or meter and has no ports. Leave port out, or name a pump, valve or other device."
	var/list/roles = list()
	for(var/i in 1 to device.device_type)
		roles += get_port_role(device, i)
	var/number = text2num(value)
	if(!isnull(number) && number >= 1 && number <= device.device_type && number == round(number))
		return number
	var/list/matches = list()
	for(var/i in 1 to device.device_type)
		if(roles[i] == value)
			return i
		if(findtext(roles[i], value))
			matches += i
	if(length(matches) == 1)
		return matches[1]
	var/list/valid = list()
	for(var/i in 1 to device.device_type)
		valid += "[i] = [roles[i]]"
	return "[device.name] has no single port \"[value]\". Set port to one of: [valid.Join(", ")]."

/// Returns the trace of a device: one block per port (only the given port if set), or per pipe network the thing touches.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/trace(atom/thing, mob/viewer, port)
	var/list/blocks = list()
	if(istype(thing, /obj/machinery/atmospherics/components))
		var/obj/machinery/atmospherics/components/device = thing
		for(var/i in 1 to device.device_type)
			if(port && port != i)
				continue
			var/label = "Port [i] ([get_port_role(device, i)], [describe_node_side(device, device.nodes[i])])"
			blocks += describe_network(device, label, device.parents[i], viewer)
	else if(istype(thing, /obj/machinery/atmospherics/pipe))
		var/obj/machinery/atmospherics/pipe/pipe = thing
		blocks += describe_network(pipe, "This pipe", pipe.parent, viewer)
	else if(istype(thing, /obj/machinery/meter))
		var/obj/machinery/meter/meter = thing
		var/obj/machinery/atmospherics/pipe/metered = meter.target
		blocks += describe_network(meter, "Metered pipe", metered?.parent, viewer)
	if(!length(blocks))
		return error("[thing.name] has no pipe ports to trace. Name a pump, valve, vent, pipe or similar device.")
	var/text = "[thing.name]:\n[blocks.Join("\n")]"
	if(findtext(text, AI_API_ENG_LINK_ARROW))
		text += "\n[get_follow_hint()]"
	return success(text)

/// Returns the line that tells the model how to step along a link, shown once per result.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/get_follow_hint()
	return "To follow a link: [trace_name] with target set to the device's handle and port set to the port name, such as \"output\"."

/// Returns the text of one pipe network: its gas, then the devices on it other than the traced thing, nearest first and capped.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/describe_network(atom/origin, label, datum/pipenet/network, mob/viewer)
	if(!network)
		return "[label]: not connected to a pipe network."
	var/list/lines = list("[label]: network of [length(network.members)] pipes, [describe_mix(network.air)]")
	var/list/by_distance = list()
	for(var/obj/machinery/atmospherics/components/device as anything in network.other_atmos_machines)
		if(device != origin && !is_vent(device))
			by_distance[device] = origin.z == device.z ? get_dist(origin, device) : INFINITY
	if(length(by_distance))
		by_distance = sortTim(by_distance, GLOBAL_PROC_REF(cmp_numeric_asc), TRUE)
		var/shown = 0
		for(var/obj/machinery/atmospherics/components/device as anything in by_distance)
			if(shown++ >= AI_API_ENG_MAX_DEVICES)
				break
			lines += "  [name_with_handle(viewer, device)] ([device.x],[device.y]): [describe_settings(device)][describe_links(device, network)]"
		if(length(by_distance) > shown)
			lines += "  ...and [length(by_distance) - shown] more devices."
	else
		lines += "  No other devices on this network."
	var/summary = describe_vent_counts(network)
	if(summary)
		lines += "  [summary]"
	return lines.Join("\n")

/// Returns TRUE for a vent or scrubber, which the network tools count and pipe_vents lists.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/is_vent(obj/machinery/atmospherics/components/device)
	return istype(device, /obj/machinery/atmospherics/components/unary/vent_pump) || istype(device, /obj/machinery/atmospherics/components/unary/vent_scrubber)

/// Returns "42 vents, 38 scrubbers (pipe_vents)" for the network, or "" if it has none.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/describe_vent_counts(datum/pipenet/network)
	var/vents = 0
	var/scrubbers = 0
	for(var/obj/machinery/atmospherics/components/device as anything in network.other_atmos_machines)
		if(istype(device, /obj/machinery/atmospherics/components/unary/vent_pump))
			vents++
		else if(istype(device, /obj/machinery/atmospherics/components/unary/vent_scrubber))
			scrubbers++
	if(!vents && !scrubbers)
		return ""
	return "[vents] vents, [scrubbers] scrubbers ([vents_name])"

/// Returns "; output -> 12-pipe net, 4500 kPa n2 90%" for the ports of a device that are not on the network, or "" for a device with one port.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/describe_links(obj/machinery/atmospherics/components/device, datum/pipenet/network)
	var/list/links = list()
	for(var/i in 1 to device.device_type)
		if(device.parents[i] != network)
			links += "[get_port_role(device, i)][AI_API_ENG_LINK_ARROW][describe_link(device.parents[i])]"
	return length(links) ? "; [links.Join("; ")]" : ""

/// Returns a pipe network in a few words: pipe count, pressure and its main gas. "nothing" if there is no network.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/describe_link(datum/pipenet/network)
	if(!network)
		return "nothing"
	var/datum/gas_mixture/air = network.air
	var/total_moles = air?.total_moles()
	if(!total_moles)
		return "[length(network.members)]-pipe net, empty"
	var/list/gas_ids = GAS_META[META_GAS_ID]
	var/main_gas
	var/main_moles = 0
	for(var/gas_path, amount in air.moles)
		if(amount > main_moles)
			main_moles = amount
			main_gas = gas_path
	return "[length(network.members)]-pipe net, [round(air.return_pressure())] kPa [gas_ids[main_gas]] [round(main_moles / total_moles * 100)]%"

/// Returns the role of a port of a device: input, output, side or the like.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/get_port_role(obj/machinery/atmospherics/components/device, port)
	if(device.device_type == UNARY)
		return "port"
	if(istype(device, /obj/machinery/atmospherics/components/binary/valve))
		return "side [port]"
	if(device.device_type == BINARY)
		return port == 1 ? "input" : "output"
	if(istype(device, /obj/machinery/atmospherics/components/trinary/filter))
		return port == 1 ? "input" : (port == 2 ? "filtered output" : "main output")
	return port == 3 ? "output" : "input [port]"

/// Returns one page of the lines, with a note on how to get the next.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/page_text(list/lines, page)
	var/pages = max(CEILING(length(lines) / AI_API_NET_PAGE_LINES, 1), 1)
	page = min(page, pages)
	var/first = (page - 1) * AI_API_NET_PAGE_LINES + 1
	var/list/shown = lines.Copy(first, min(first + AI_API_NET_PAGE_LINES, length(lines) + 1))
	shown += "Page [page] of [pages].[page < pages ? " Call again with page [page + 1] for the rest." : ""]"
	return shown.Join("\n")

/// Returns the settings of an atmos device in short words: on or off, then what its type sets.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/describe_settings(obj/machinery/atmospherics/components/device)
	var/list/settings = list()
	if(istype(device, /obj/machinery/atmospherics/components/binary/valve))
		settings += device.on ? "open" : "closed"
	else
		settings += device.on ? "on" : "off"
	if(istype(device, /obj/machinery/atmospherics/components/binary/pump))
		var/obj/machinery/atmospherics/components/binary/pump/pump = device
		settings += "target [round(pump.target_pressure)] kPa"
	else if(istype(device, /obj/machinery/atmospherics/components/binary/volume_pump))
		var/obj/machinery/atmospherics/components/binary/volume_pump/volume_pump = device
		settings += "rate [round(volume_pump.transfer_rate)] L/s"
	else if(istype(device, /obj/machinery/atmospherics/components/binary/passive_gate))
		var/obj/machinery/atmospherics/components/binary/passive_gate/gate = device
		settings += "target [round(gate.target_pressure)] kPa"
	else if(istype(device, /obj/machinery/atmospherics/components/binary/pressure_valve))
		var/obj/machinery/atmospherics/components/binary/pressure_valve/pressure_valve = device
		settings += "opens at [round(pressure_valve.target_pressure)] kPa"
	else if(istype(device, /obj/machinery/atmospherics/components/trinary/filter))
		var/obj/machinery/atmospherics/components/trinary/filter/filter = device
		settings += "rate [round(filter.transfer_rate)] L/s"
		settings += "filters [describe_gases(filter.filter_type)]"
	else if(istype(device, /obj/machinery/atmospherics/components/trinary/mixer))
		var/obj/machinery/atmospherics/components/trinary/mixer/mixer = device
		settings += "target [round(mixer.target_pressure)] kPa"
		settings += "mix [round(mixer.node1_concentration * 100)]% / [round(mixer.node2_concentration * 100)]%"
	else if(istype(device, /obj/machinery/atmospherics/components/unary/vent_pump))
		var/obj/machinery/atmospherics/components/unary/vent_pump/vent = device
		settings += vent.pump_direction == ATMOS_DIRECTION_RELEASING ? "releasing" : "siphoning"
		if(vent.pressure_checks & ATMOS_EXTERNAL_BOUND)
			settings += "room limit [round(vent.external_pressure_bound)] kPa"
		if(vent.pressure_checks & ATMOS_INTERNAL_BOUND)
			settings += "pipe limit [round(vent.internal_pressure_bound)] kPa"
	else if(istype(device, /obj/machinery/atmospherics/components/unary/vent_scrubber))
		var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber = device
		settings += scrubber.scrubbing == ATMOS_DIRECTION_SCRUBBING ? "scrubbing [describe_gases(scrubber.filter_types)]" : "siphoning"
		settings += "extended range [scrubber.widenet ? "on" : "off"]"
	else if(istype(device, /obj/machinery/atmospherics/components/unary/portables_connector))
		var/obj/machinery/atmospherics/components/unary/portables_connector/connector = device
		settings += connector.connected_device ? "holding [connector.connected_device.name]" : "empty"
	return settings.Join(", ")

/// Returns the names of gas typepaths (or gas ids) as text, or "nothing" for an empty list.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/describe_gases(list/gases)
	if(!length(gases))
		return "nothing"
	var/list/cached_gas_name = GAS_META[META_GAS_NAME]
	var/list/names = list()
	for(var/gas in gases)
		names += ispath(gas) ? (cached_gas_name[gas] || "unknown gas") : "[gas]"
	return english_list(names)
