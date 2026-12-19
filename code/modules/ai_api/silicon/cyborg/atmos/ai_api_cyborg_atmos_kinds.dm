/**
 * What cyborg_pipe_device knows about the devices it can take out: their kind, their ports and which ports a straight pipe joins.
 */

/// Returns the kind name of an inline device the tool supports (AI_API_PIPE_DEVICE_KIND_*), or null for anything else.
/proc/ai_api_pipe_device_kind(atom/thing)
	if(istype(thing, /obj/machinery/atmospherics/components/binary/valve/digital))
		return AI_API_PIPE_DEVICE_KIND_DIGITAL_VALVE
	if(istype(thing, /obj/machinery/atmospherics/components/binary/valve))
		return AI_API_PIPE_DEVICE_KIND_MANUAL_VALVE
	if(istype(thing, /obj/machinery/atmospherics/components/binary/pump))
		return AI_API_PIPE_DEVICE_KIND_PUMP
	if(istype(thing, /obj/machinery/atmospherics/components/binary/volume_pump))
		return AI_API_PIPE_DEVICE_KIND_VOLUME_PUMP
	if(istype(thing, /obj/machinery/atmospherics/components/binary/passive_gate))
		return AI_API_PIPE_DEVICE_KIND_GATE
	if(istype(thing, /obj/machinery/atmospherics/components/trinary/filter))
		return AI_API_PIPE_DEVICE_KIND_FILTER
	if(istype(thing, /obj/machinery/atmospherics/components/trinary/mixer))
		return AI_API_PIPE_DEVICE_KIND_MIXER
	return null

/// Returns TRUE for the two valve kinds, which have no on switch the game checks before unwrenching.
/proc/ai_api_pipe_device_is_valve(kind)
	return kind == AI_API_PIPE_DEVICE_KIND_MANUAL_VALVE || kind == AI_API_PIPE_DEVICE_KIND_DIGITAL_VALVE

/// Returns TRUE for a pump or gate: removing one joins two pipenets that it kept apart.
/proc/ai_api_pipe_device_is_pump_like(kind)
	return kind == AI_API_PIPE_DEVICE_KIND_PUMP || kind == AI_API_PIPE_DEVICE_KIND_VOLUME_PUMP || kind == AI_API_PIPE_DEVICE_KIND_GATE

/// Returns the names of the ports of a device of the kind, in port order.
/proc/ai_api_pipe_device_port_names(kind)
	switch(kind)
		if(AI_API_PIPE_DEVICE_KIND_FILTER)
			return list("input", "filtered output", "main output")
		if(AI_API_PIPE_DEVICE_KIND_MIXER)
			return list("input 1", "input 2", "output")
		if(AI_API_PIPE_DEVICE_KIND_MANUAL_VALVE, AI_API_PIPE_DEVICE_KIND_DIGITAL_VALVE)
			return list("side 1", "side 2")
	return list("input", "output")

/// Returns the directions the ports of the device face, in port order, as the game connects them.
/proc/ai_api_pipe_device_port_dirs(obj/machinery/atmospherics/components/device)
	return device.get_node_connects()

/// Returns the directions a straight pipe in its place joins: the first port and the last one, which lie in a line.
/proc/ai_api_pipe_device_joined_dirs(obj/machinery/atmospherics/components/device)
	var/list/port_dirs = ai_api_pipe_device_port_dirs(device)
	return port_dirs[1] | port_dirs[device.device_type]

/// Returns the number of the port a straight pipe leaves open (the side port of a filter or mixer), or 0 when it has none.
/proc/ai_api_pipe_device_dropped_port(obj/machinery/atmospherics/components/device)
	return device.device_type > BINARY ? 2 : 0

/// Returns the pressure of the pipenet on a port in kPa, or null when the port has no pipenet.
/proc/ai_api_pipe_device_port_pressure(obj/machinery/atmospherics/components/device, port)
	var/datum/pipenet/network = device.parents[port]
	return network?.air ? network.air.return_pressure() : null

/**
 * Returns how far the pressure at the device is above the room's, in kPa, as wrench_act measures it before it decides whether to throw the user.
 *
 * The game counts the device's own air as the room's (return_air of an object is its tile's), so only a port with no pipe on it adds pressure.
 */
/proc/ai_api_pipe_device_pressure_delta(obj/machinery/atmospherics/components/device)
	var/datum/gas_mixture/environment = device.loc?.return_air()
	var/datum/gas_mixture/inside = device.return_air()
	if(!environment || !inside)
		return 0
	var/delta = inside.return_pressure() - environment.return_pressure()
	var/list/mixes = device.return_analyzable_air()
	for(var/port in 1 to device.device_type)
		if(device.nodes[port] || !mixes[port])
			continue
		var/datum/gas_mixture/mix = mixes[port]
		delta = max(delta, mix.return_pressure() - environment.return_pressure())
	return delta

/// Returns how many ports of the device have no pipe on them. Their gas is dumped on the tile when the device comes off.
/proc/ai_api_pipe_device_unconnected_ports(obj/machinery/atmospherics/components/device)
	var/count = 0
	for(var/port in 1 to device.device_type)
		if(!device.nodes[port])
			count++
	return count
