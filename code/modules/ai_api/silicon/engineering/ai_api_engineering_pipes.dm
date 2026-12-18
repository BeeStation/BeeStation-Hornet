/**
 * Says what a visible atmos device connects to.
 *
 * For each port of the device, the pipe network on it: its gas, and the named devices on that network
 * with their settings, nearest first. A network is the pipe network datum (/datum/pipenet) the game itself uses.
 */
/datum/ai_api_tool/awareness/engineering/pipe_trace
	name = "pipe_trace"
	description = "Trace what an atmos device connects to. Give the name of a pump, filter, mixer, valve, vent, scrubber, connector, meter or pipe you can see. For each port you get the pipe network on it, and the named devices on that network with their settings (on or off, target pressure or rate, filtered gas), nearest first. Use look or search_view for names."

/datum/ai_api_tool/awareness/engineering/pipe_trace/build_input_schema()
	return make_schema(list("target" = text_property("Name of a visible pipe, pump, filter, mixer, valve, vent, scrubber, connector or meter.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("target"))

/datum/ai_api_tool/awareness/engineering/pipe_trace/get_target_hint()
	return "Call search_view with query \"pump\", \"pipe\", \"vent\" or \"valve\" for exact names."

/datum/ai_api_tool/awareness/engineering/pipe_trace/is_target(atom/thing)
	return istype(thing, /obj/machinery/atmospherics/components) || istype(thing, /obj/machinery/atmospherics/pipe) || istype(thing, /obj/machinery/meter)

/datum/ai_api_tool/awareness/engineering/pipe_trace/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/viewer = get_ready_viewer(brain)
	if(istype(viewer, /datum/ai_api_tool_result))
		return viewer
	var/query = get_text_arg(input, "target", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("No target was given. Set target to the name of a visible pump, valve, vent, pipe or other atmos device. [get_target_hint()]")
	var/found = resolve_target(viewer, query)
	if(istext(found))
		return error(found)
	return trace(found)

/// Returns the trace of a device: one block per port, or per pipe network the device touches.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/trace(atom/thing)
	var/list/blocks = list()
	if(istype(thing, /obj/machinery/atmospherics/components))
		var/obj/machinery/atmospherics/components/device = thing
		for(var/i in 1 to device.device_type)
			var/label = "Port [i] ([describe_node_side(device, device.nodes[i])])"
			blocks += describe_network(device, label, device.parents[i])
	else if(istype(thing, /obj/machinery/atmospherics/pipe))
		var/obj/machinery/atmospherics/pipe/pipe = thing
		blocks += describe_network(pipe, "This pipe", pipe.parent)
	else if(istype(thing, /obj/machinery/meter))
		var/obj/machinery/meter/meter = thing
		var/obj/machinery/atmospherics/pipe/metered = meter.target
		blocks += describe_network(meter, "Metered pipe", metered?.parent)
	if(!length(blocks))
		return error("[thing.name] has no pipe ports to trace. Name a pump, valve, vent, pipe or similar device.")
	return success("[thing.name]:\n[blocks.Join("\n")]")

/// Returns the text of one pipe network: its gas, then the devices on it other than the traced thing, nearest first and capped.
/datum/ai_api_tool/awareness/engineering/pipe_trace/proc/describe_network(atom/origin, label, datum/pipenet/network)
	if(!network)
		return "[label]: not connected to a pipe network."
	var/list/lines = list("[label]: network of [length(network.members)] pipes, [describe_mix(network.air)]")
	var/list/by_distance = list()
	for(var/obj/machinery/atmospherics/components/device as anything in network.other_atmos_machines)
		if(device != origin)
			by_distance[device] = origin.z == device.z ? get_dist(origin, device) : INFINITY
	if(!length(by_distance))
		lines += "  No other devices on this network."
		return lines.Join("\n")
	by_distance = sortTim(by_distance, GLOBAL_PROC_REF(cmp_numeric_asc), TRUE)
	var/shown = 0
	for(var/obj/machinery/atmospherics/components/device as anything in by_distance)
		if(shown++ >= AI_API_ENG_MAX_DEVICES)
			break
		lines += "  [device.name] in [get_area_name(device, TRUE) || "unknown"]: [describe_settings(device)]"
	if(length(by_distance) > shown)
		lines += "  ...and [length(by_distance) - shown] more devices."
	return lines.Join("\n")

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
	else if(istype(device, /obj/machinery/atmospherics/components/unary/vent_scrubber))
		var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber = device
		settings += scrubber.scrubbing == ATMOS_DIRECTION_SCRUBBING ? "scrubbing [describe_gases(scrubber.filter_types)]" : "siphoning"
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
