/**
 * The machines of one supermatter engine, found by following its real pipe networks.
 *
 * Starts at the vents that open into the crystal's room: vent pumps blow coolant in, scrubbers suck waste out.
 * From their pipe networks it walks over every device that joins two networks (pumps, valves, filters)
 * and notes how many hops each network is from the coolant side and from the waste side.
 * Nothing is hard-coded to a map: it reads whatever pipes the round has, so it fits Box, Delta, Echo and Flan alike.
 */
/datum/ai_api_sm_engine
	/// The crystal the engine feeds.
	var/obj/machinery/power/supermatter_crystal/crystal
	/// The turfs of the crystal's room, as an assoc list of turf to TRUE.
	var/list/chamber = list()
	/// The vent pumps that blow gas into the room.
	var/list/obj/machinery/atmospherics/components/unary/vent_pump/vents = list()
	/// The scrubbers that take gas out of the room.
	var/list/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubbers = list()
	/// Hops from the coolant vents of each pipe network reached. Assoc list of network to number.
	var/list/supply_depth = list()
	/// Hops from the scrubbers of each pipe network reached. Assoc list of network to number.
	var/list/waste_depth = list()
	/// Every device on the networks reached that is within range of the crystal.
	var/list/obj/machinery/atmospherics/components/devices = list()
	/// How many heat-exchanging pipes (radiators) the networks reached have.
	var/radiator_count = 0

/datum/ai_api_sm_engine/New(obj/machinery/power/supermatter_crystal/crystal)
	src.crystal = crystal
	map_chamber()
	find_vents()
	var/list/supply_seeds = list()
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in vents)
		supply_seeds += vent.parents[1]
	var/list/waste_seeds = list()
	for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber as anything in scrubbers)
		waste_seeds += scrubber.parents[1]
	supply_depth = spread(supply_seeds)
	waste_depth = spread(waste_seeds)
	collect_devices()

/// Walks the open turfs the crystal's air can reach, never into space, to learn which turfs make up its room.
/datum/ai_api_sm_engine/proc/map_chamber()
	var/turf/start = get_turf(crystal)
	if(!start)
		return
	chamber[start] = TRUE
	var/list/queue = list(start)
	var/head = 1
	while(head <= length(queue) && length(chamber) < AI_API_SM_MAX_CHAMBER_TURFS)
		var/turf/current = queue[head++]
		for(var/turf/next as anything in current.atmos_adjacent_turfs)
			if(chamber[next] || isspaceturf(next) || next.z != start.z)
				continue
			chamber[next] = TRUE
			queue += next

/// Finds the vents and scrubbers in the room. If the walk found none, takes those within a few tiles instead.
/datum/ai_api_sm_engine/proc/find_vents()
	for(var/turf/tile as anything in chamber)
		add_vents_at(tile)
	if(length(vents) || length(scrubbers))
		return
	for(var/turf/tile in range(AI_API_SM_FALLBACK_RANGE, crystal))
		add_vents_at(tile)

/// Adds the vent pumps and scrubbers on a turf that sit on a pipe network.
/datum/ai_api_sm_engine/proc/add_vents_at(turf/tile)
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent in tile)
		if(vent.parents[1])
			vents += vent
	for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber in tile)
		if(scrubber.parents[1])
			scrubbers += scrubber

/// Returns whether a device is close enough to the crystal to be part of its engine.
/datum/ai_api_sm_engine/proc/is_near(atom/thing)
	return thing.z == crystal.z && get_dist(thing, crystal) <= AI_API_SM_ENGINE_RANGE

/// Returns the hops from the seed networks to every network reachable over devices near the crystal, as an assoc list of network to number.
/datum/ai_api_sm_engine/proc/spread(list/seeds, open_only = FALSE)
	var/list/depth = list()
	var/list/queue = list()
	for(var/datum/pipenet/seed as anything in seeds)
		if(isnull(depth[seed]))
			depth[seed] = 0
			queue += seed
	var/head = 1
	while(head <= length(queue) && length(depth) < AI_API_SM_MAX_NETWORKS)
		var/datum/pipenet/current = queue[head++]
		for(var/obj/machinery/atmospherics/components/device as anything in current.other_atmos_machines)
			if(!is_near(device) || (open_only && is_closed_valve(device)))
				continue
			for(var/datum/pipenet/next as anything in device.parents)
				if(!next || !isnull(depth[next]))
					continue
				depth[next] = depth[current] + 1
				queue += next
	return depth

/// Collects the devices on the reached networks that are near the crystal, and counts the radiator pipes.
/datum/ai_api_sm_engine/proc/collect_devices()
	var/list/networks = assoc_to_keys(supply_depth) | assoc_to_keys(waste_depth)
	for(var/datum/pipenet/network as anything in networks)
		for(var/obj/machinery/atmospherics/components/device as anything in network.other_atmos_machines)
			if(is_near(device))
				devices |= device
		for(var/obj/machinery/atmospherics/pipe/heat_exchanging/radiator in network.members)
			radiator_count++

/// Returns the devices of a type, nearest the crystal first.
/datum/ai_api_sm_engine/proc/get_devices(device_type)
	var/list/found = list()
	for(var/obj/machinery/atmospherics/components/device as anything in devices)
		if(istype(device, device_type))
			found[device] = get_dist(device, crystal)
	return assoc_to_keys(sortTim(found, GLOBAL_PROC_REF(cmp_numeric_asc), TRUE))

/// Returns the hops of a network from the coolant vents, or a very large number if it is not reached from them.
/datum/ai_api_sm_engine/proc/get_supply_depth(datum/pipenet/network)
	return isnull(supply_depth[network]) ? INFINITY : supply_depth[network]

/// Returns the hops of a network from the scrubbers, or a very large number if it is not reached from them.
/datum/ai_api_sm_engine/proc/get_waste_depth(datum/pipenet/network)
	return isnull(waste_depth[network]) ? INFINITY : waste_depth[network]

/// Returns the pumps that feed the coolant vents: the output side is nearer the vents than the input side.
/datum/ai_api_sm_engine/proc/get_loop_pumps()
	var/list/pumps = list()
	for(var/obj/machinery/atmospherics/components/binary/pump as anything in get_binary_pumps())
		if(!is_waste_pump(pump) && !is_bypass_pump(pump) && get_supply_depth(pump.parents[2]) < get_supply_depth(pump.parents[1]))
			pumps += pump
	return pumps

/// Returns the pumps that pull gas away from the scrubbers: the input side is nearer the scrubbers than the output side.
/datum/ai_api_sm_engine/proc/get_waste_pumps()
	var/list/pumps = list()
	for(var/obj/machinery/atmospherics/components/binary/pump as anything in get_binary_pumps())
		if(is_waste_pump(pump) && !is_bypass_pump(pump))
			pumps += pump
	return pumps

/// Returns every pump and volumetric pump of the engine.
/datum/ai_api_sm_engine/proc/get_binary_pumps()
	return get_devices(/obj/machinery/atmospherics/components/binary/pump) | get_devices(/obj/machinery/atmospherics/components/binary/volume_pump)

/// Returns whether a pipe network is one a coolant vent blows from (hop 0 of the supply walk).
/datum/ai_api_sm_engine/proc/is_vent_network(datum/pipenet/network)
	return !isnull(network) && supply_depth[network] == 0

/// Returns whether a pipe network is one a scrubber sucks into (hop 0 of the waste walk).
/datum/ai_api_sm_engine/proc/is_scrubber_network(datum/pipenet/network)
	return !isnull(network) && waste_depth[network] == 0

/// Returns whether a pump short-circuits the loop: named bypass, or it pumps straight from the vents' network to the scrubbers' network.
/datum/ai_api_sm_engine/proc/is_bypass_pump(obj/machinery/atmospherics/components/binary/pump)
	if(findtext(pump.name, "bypass"))
		return TRUE
	var/datum/pipenet/input = pump.parents[1]
	var/datum/pipenet/output = pump.parents[2]
	return input != output && is_vent_network(input) && is_scrubber_network(output)

/// Returns whether a valve joins the vents' network to the scrubbers' network directly, so coolant skips the chamber.
/datum/ai_api_sm_engine/proc/is_bypass_valve(obj/machinery/atmospherics/components/binary/valve/valve)
	var/datum/pipenet/first = valve.parents[1]
	var/datum/pipenet/second = valve.parents[2]
	if(first == second)
		return FALSE
	return (is_vent_network(first) && is_scrubber_network(second)) || (is_vent_network(second) && is_scrubber_network(first))

/// Returns the pumps and valves that join the input (vent) network to the output (scrubber) network. They must be off.
/datum/ai_api_sm_engine/proc/get_bypass_devices()
	var/list/found = list()
	for(var/obj/machinery/atmospherics/components/binary/pump as anything in get_binary_pumps())
		if(is_bypass_pump(pump))
			found += pump
	for(var/obj/machinery/atmospherics/components/binary/valve/valve as anything in get_devices(/obj/machinery/atmospherics/components/binary/valve))
		if(is_bypass_valve(valve))
			found += valve
	return found

/// Returns the moles of nitrogen in the pipe networks of the vents and scrubbers: the coolant the loop already holds.
/datum/ai_api_sm_engine/proc/get_loop_nitrogen()
	var/list/networks = list()
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in vents)
		networks |= vent.parents[1]
	for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber as anything in scrubbers)
		networks |= scrubber.parents[1]
	var/moles = 0
	for(var/datum/pipenet/network as anything in networks)
		moles += network.air.moles[/datum/gas/nitrogen]
	return moles

/// Returns whether a pump moves gas away from the scrubbers.
/datum/ai_api_sm_engine/proc/is_waste_pump(obj/machinery/atmospherics/components/binary/pump)
	return get_waste_depth(pump.parents[1]) < get_waste_depth(pump.parents[2])

/// Returns whether a device is a valve that is shut.
/datum/ai_api_sm_engine/proc/is_closed_valve(obj/machinery/atmospherics/components/device)
	return istype(device, /obj/machinery/atmospherics/components/binary/valve) && !device.on

/// Returns whether a pipe network has a canister standing on one of its connectors.
/datum/ai_api_sm_engine/proc/has_canister(datum/pipenet/network)
	for(var/obj/machinery/atmospherics/components/unary/portables_connector/connector in network?.other_atmos_machines)
		if(connector.connected_device)
			return TRUE
	return FALSE

/// Returns whether a pipe network has heat-exchanging pipes (a space radiator) in it.
/datum/ai_api_sm_engine/proc/is_radiator_network(datum/pipenet/network)
	for(var/obj/machinery/atmospherics/pipe/heat_exchanging/radiator in network?.members)
		return TRUE
	return FALSE

/// Returns whether a device has a radiator network on one of its ports.
/datum/ai_api_sm_engine/proc/touches_radiator(obj/machinery/atmospherics/components/device)
	for(var/datum/pipenet/network as anything in device.parents)
		if(is_radiator_network(network))
			return TRUE
	return FALSE

/// Returns the networks the coolant vents reach over open valves only, as an assoc list of network to hops.
/datum/ai_api_sm_engine/proc/get_open_reach()
	var/list/seeds = list()
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in vents)
		seeds += vent.parents[1]
	return spread(seeds, TRUE)

/// Returns whether coolant leaving the vents can come back to the scrubbers over open valves: the loop is complete.
/datum/ai_api_sm_engine/proc/is_loop_complete()
	var/list/reach = get_open_reach()
	for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber as anything in scrubbers)
		if(!isnull(reach[scrubber.parents[1]]))
			return TRUE
	return FALSE

/// Returns whether the open loop passes a freezer or a radiator, so the gas is cooled on the way round.
/datum/ai_api_sm_engine/proc/loop_passes_cooling()
	var/list/reach = get_open_reach()
	for(var/obj/machinery/atmospherics/components/unary/thermomachine/machine as anything in get_devices(/obj/machinery/atmospherics/components/unary/thermomachine))
		if(!isnull(reach[machine.parents[1]]))
			return TRUE
	for(var/datum/pipenet/network as anything in reach)
		if(is_radiator_network(network))
			return TRUE
	return FALSE
