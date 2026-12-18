/**
 * Maps the pipe networks around a device or pipe: every device on them with its state and port, the links to other networks, and each network's gas.
 *
 * Follows the networks over the devices that join them (pumps, valves, filters, mixers) for a few hops, so one call shows
 * a whole loop with its bypass pumps and radiators. Takes a name or "x,y" of any tile a camera covers.
 */
/datum/ai_api_tool/awareness/engineering/pipe_trace/network
	name = "pipe_network"
	description = "Map the pipe network a device or pipe is on: devices with (x,y), state, ports and network, links between networks, gas and pressure per network. Target must be on a camera-covered tile. Long maps come in pages."

/datum/ai_api_tool/awareness/engineering/pipe_trace/network/build_input_schema()
	return make_schema(list(
		"target" = text_property("Device name, or \"x,y\" of its tile.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"hops" = number_property("Devices outward to follow.", 0, AI_API_NET_MAX_HOPS),
		"page" = number_property("Page, from 1.", 1, 50),
	), list("target"))

/datum/ai_api_tool/awareness/engineering/pipe_trace/network/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/viewer = get_ready_viewer(brain)
	if(istype(viewer, /datum/ai_api_tool_result))
		return viewer
	var/query = get_text_arg(input, "target", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("No target was given. Set target to a device name or \"x,y\". [get_target_hint()]")
	var/found = resolve_target(viewer, query)
	if(istext(found))
		return error(found)
	var/hops = get_number_arg(input, "hops", 0, AI_API_NET_MAX_HOPS)
	if(isnull(hops))
		hops = AI_API_NET_DEFAULT_HOPS
	var/page = get_number_arg(input, "page", 1, 50)
	var/list/networks = get_networks(found, hops)
	if(!length(networks))
		return error("[found] is not on a pipe network. Name a connected pipe or device, or give another \"x,y\".")
	return success(page_text(describe_map(networks, viewer), page || 1))

/// Returns the pipe networks of a thing, then the ones reached over devices for the hops, as an assoc list of network to number (1 first).
/datum/ai_api_tool/awareness/engineering/pipe_trace/network/proc/get_networks(atom/thing, hops)
	var/list/found = list()
	var/list/queue = list()
	var/list/depth = list()
	if(istype(thing, /obj/machinery/atmospherics/components))
		var/obj/machinery/atmospherics/components/device = thing
		for(var/datum/pipenet/network as anything in device.parents)
			if(network)
				queue += network
	else if(istype(thing, /obj/machinery/atmospherics/pipe))
		var/obj/machinery/atmospherics/pipe/pipe = thing
		if(pipe.parent)
			queue += pipe.parent
	else if(istype(thing, /obj/machinery/meter))
		var/obj/machinery/meter/meter = thing
		var/obj/machinery/atmospherics/pipe/metered = meter.target
		if(metered?.parent)
			queue += metered.parent
	for(var/datum/pipenet/network as anything in queue)
		depth[network] = 0
	var/head = 1
	while(head <= length(queue) && length(found) < AI_API_NET_MAX_NETWORKS)
		var/datum/pipenet/current = queue[head++]
		found[current] = length(found) + 1
		if(depth[current] >= hops)
			continue
		for(var/obj/machinery/atmospherics/components/device as anything in current.other_atmos_machines)
			for(var/datum/pipenet/next as anything in device.parents)
				if(next && isnull(depth[next]))
					depth[next] = depth[current] + 1
					queue += next
	return found

/// Returns every line of the map: networks with their gas and devices, then the links between networks.
/datum/ai_api_tool/awareness/engineering/pipe_trace/network/proc/describe_map(list/networks, mob/viewer)
	var/list/lines = list()
	var/list/links = list()
	for(var/datum/pipenet/network as anything in networks)
		var/id = networks[network]
		lines += "Network N[id]: [length(network.members)] pipes[get_radiator_note(network)], [describe_mix(network.air)]"
		for(var/obj/machinery/atmospherics/components/device as anything in network.other_atmos_machines)
			if(is_vent(device))
				continue
			lines += "  [device.name] [handle_tag(viewer, device)] ([device.x],[device.y]) [describe_ports(device, network, networks)]: [describe_state(device)]"
			if(length(device.parents) > 1)
				links[device] = TRUE
		var/summary = describe_vent_counts(network)
		if(summary)
			lines += "  [summary]"
	if(length(links))
		lines += "Links between networks:"
		for(var/obj/machinery/atmospherics/components/device as anything in links)
			lines += "  [device.name] [handle_tag(viewer, device)] ([device.x],[device.y]) [describe_ports(device, null, networks)]"
	if(findtext(lines.Join(), AI_API_ENG_LINK_ARROW))
		lines += get_follow_hint()
	return lines

/// Returns " with N radiator pipes" when the network has heat-exchanging pipes, else "".
/datum/ai_api_tool/awareness/engineering/pipe_trace/network/proc/get_radiator_note(datum/pipenet/network)
	var/count = 0
	for(var/obj/machinery/atmospherics/pipe/heat_exchanging/radiator in network.members)
		count++
	return count ? " ([count] radiator pipes)" : ""

/// Returns the ports of a device as text: the network and port role of each, or only the ones on the given network.
/datum/ai_api_tool/awareness/engineering/pipe_trace/network/proc/describe_ports(obj/machinery/atmospherics/components/device, datum/pipenet/only, list/networks)
	var/list/ports = list()
	for(var/i in 1 to device.device_type)
		var/datum/pipenet/network = device.parents[i]
		if(only && network != only)
			continue
		var/network_text = network ? (networks[network] ? "N[networks[network]]" : "beyond the map[AI_API_ENG_LINK_ARROW][describe_link(network)]") : "nothing"
		ports += "[get_port_role(device, i)] on [network_text]"
	return "(" + ports.Join(", ") + ")"

/// Returns the settings of a device, with the facts the loop depends on that pipe_trace leaves out.
/datum/ai_api_tool/awareness/engineering/pipe_trace/network/proc/describe_state(obj/machinery/atmospherics/components/device)
	var/text = describe_settings(device)
	if(istype(device, /obj/machinery/atmospherics/components/unary/thermomachine))
		var/obj/machinery/atmospherics/components/unary/thermomachine/machine = device
		text += ", target [round(machine.target_temperature)] K"
	else if(istype(device, /obj/machinery/atmospherics/components/unary/heat_exchanger))
		text += ", radiator"
	else if(istype(device, /obj/machinery/atmospherics/components/unary/portables_connector))
		var/obj/machinery/atmospherics/components/unary/portables_connector/connector = device
		var/obj/machinery/portable_atmospherics/canister/can = connector.connected_device
		if(istype(can))
			text += ", canister valve [can.valve_open ? "OPEN" : "CLOSED"]"
	if(!device.is_operational)
		text += ", NO POWER"
	return text
