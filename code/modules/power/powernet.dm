////////////////////////////////////////////
// POWERNET DATUM
// each contiguous network of cables & nodes
/////////////////////////////////////
/datum/powernet
	/// unique id
	var/number
	/// all cables & junctions
	var/list/cables = list()
	/// all connected machines
	var/list/nodes = list()

	/// the current load on the powernet, increased by each machine at processing
	var/load = 0
	/// what available power was gathered last tick, then becomes...
	var/newavail = 0
	/// ...the current available power in the powernet
	var/avail = 0
	/// the available power as it appears on the power console (gradually updated)
	var/viewavail = 0
	/// the load as it appears on the power console (gradually updated)
	var/viewload = 0
	/// excess power on the powernet (typically avail-load)
	var/netexcess = 0
	/// load applied to powernet between power ticks.
	var/delayedload = 0
	/// Is this powernet queued for a full reconsolidation in the powernet subsystem?
	var/dirty = FALSE

/datum/powernet/New()
	SSmachines.powernets += src
	// Unique index for this powernet
	number = ++SSmachines.unique_powernets

/datum/powernet/Destroy()
	//Go away references, you suck!
	for(var/obj/structure/cable/linked_cable as anything in cables)
		linked_cable.powernet = null
	cables = null
	for(var/obj/machinery/power/linked_machine as anything in nodes)
		linked_machine.powernet = null
	nodes = null

	SSmachines.powernets -= src
	if(dirty)
		SSmachines.dirty_powernets -= src
	return ..()

/datum/powernet/proc/is_empty()
	return !cables.len && !nodes.len

/**
 * Removes a cable from this powernet
 * We delete ourselves if we're found to be empty after removing the cable
 */
/datum/powernet/proc/remove_cable(obj/structure/cable/cable)
	cables -= cable
	cable.powernet = null
	if(is_empty())
		qdel(src)
	else
		SSmachines.queue_recalculation(src)

/**
 * Adds a cable to this powernet
 */
/datum/powernet/proc/add_cable(obj/structure/cable/cable)
	if(cable.powernet)
		if(cable.powernet == src)
			return
		cable.powernet.remove_cable(cable)
	cable.powernet = src
	cables += cable

/**
 * Removes a machine from this powernet
 * We delete ourselves if we're found to be empty after removing the machine
 */
/datum/powernet/proc/remove_machine(obj/machinery/power/machine)
	nodes -= machine
	machine.powernet = null
	if(is_empty())
		qdel(src)

//add a power machine to the current powernet
//Warning : this proc DON'T check if the machine exists
/datum/powernet/proc/add_machine(obj/machinery/power/machine)
	if(machine.powernet)
		if(machine.powernet == src)
			return
		machine.disconnect_from_network()
	machine.powernet = src
	nodes += machine

//handles the power changes in the powernet
//called every ticks by the powernet controller
/datum/powernet/proc/reset()
	//see if there's a surplus of power remaining in the powernet and stores unused power in the SMES
	netexcess = avail - load

	if(netexcess > 100 && nodes && length(nodes))		// if there was excess power last cycle
		for(var/obj/machinery/power/smes/S in nodes)	// find the SMESes in the network
			S.restore()				// and restore some of the power that was used

	// update power consoles
	viewavail = round(0.8 * viewavail + 0.2 * avail)
	viewload = round(0.8 * viewload + 0.2 * load)

	// reset the powernet
	load = delayedload
	delayedload = 0
	avail = newavail
	newavail = 0

/datum/powernet/proc/get_electrocute_damage()
	if(avail >= 1000)
		return clamp(20 + round(avail/25000), 20, 195) + rand(-5,5)
	else
		return 0

/obj/structure/cable/var/_last_repropogation_update

/// Repropogate the cables on the network, and make sure that all points along our
/// cables are reachable from any other point in the cable.
/datum/powernet/proc/repropogate_cables()
	var/list/powernet_id_array = list()
	// We need a unique propogation identifier to be able to determine if the cable
	// was queued by this propogation run
	var/unique_propogation_identifier = ++SSmachines.unique_powernets
	for (var/i in 1 to length(cables))
		// We already belong
		var/obj/structure/cable/processing_wire = cables[i]
		if (!isnull(powernet_id_array[processing_wire]))
			continue
		var/datum/powernet/new_powernet = i == 1 ? src : new /datum/powernet
		var/list/to_process = list(processing_wire)
		processing_wire._last_repropogation_update = unique_propogation_identifier
		// Process all nodes that can be reached
		while (length(to_process))
			processing_wire = to_process[to_process.len]
			to_process.len--
			powernet_id_array[processing_wire] = new_powernet
			// Process adjacent nodes
			for (var/obj/structure/cable/linked_cable as anything in processing_wire.get_connected_cables())
				if (linked_cable._last_repropogation_update != unique_propogation_identifier)
					linked_cable._last_repropogation_update = unique_propogation_identifier
					to_process += linked_cable
			if (processing_wire.up && processing_wire.up._last_repropogation_update != unique_propogation_identifier)
				processing_wire.up._last_repropogation_update = unique_propogation_identifier
				to_process += processing_wire.up
			if (processing_wire.down && processing_wire.down._last_repropogation_update != unique_propogation_identifier)
				processing_wire.down._last_repropogation_update = unique_propogation_identifier
				to_process += processing_wire.down

	for (var/_processing_wire, _new_powernet in powernet_id_array)
		var/obj/structure/cable/processing_wire = _processing_wire
		var/datum/powernet/new_powernet = _new_powernet
		new_powernet.add_cable(processing_wire)
		// Get connected machines
		if (!processing_wire.has_power_node)
			continue
		for (var/obj/machinery/power/powered_machine in processing_wire.loc)
			if (!powered_machine.anchored)
				continue
			if (!powered_machine.connect_to_network())
				powered_machine.disconnect_from_network()
