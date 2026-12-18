/**
 * Reads the gases of something the viewer can see, like an atmos analyzer: pressure, temperature and the share of each gas.
 *
 * A machine, canister, pipe or device gives its own gas (a device with several ports gives one reading per port).
 * An area name gives what its air alarm reads, the same figures the air alarm interface shows.
 */
/datum/ai_api_tool/awareness/engineering/atmos_scan
	name = "atmos_scan"
	description = "Read the gas of something you can see, like an analyzer: pressure, temperature and the share of each gas. Target is the name of a canister, pipe, pump, vent or other atmos device (a device with several ports gives a reading per port), or an area name for the reading of its air alarm. Use look or search_view for names."

/datum/ai_api_tool/awareness/engineering/atmos_scan/build_input_schema()
	return make_schema(list("target" = text_property("Name of a visible canister, pipe, atmos device or air alarm, or the name of an area with an air alarm.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("target"))

/datum/ai_api_tool/awareness/engineering/atmos_scan/get_target_hint()
	return "Call search_view with query \"pipe\", \"canister\" or \"pump\" for exact names, or give an area name."

/datum/ai_api_tool/awareness/engineering/atmos_scan/is_target(atom/thing)
	return istype(thing, /obj/machinery/airalarm) || !isnull(get_analyzable_air(thing))

/datum/ai_api_tool/awareness/engineering/atmos_scan/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/viewer = get_ready_viewer(brain)
	if(istype(viewer, /datum/ai_api_tool_result))
		return viewer
	var/query = get_text_arg(input, "target", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("No target was given. Set target to the name of a visible canister, pipe or device, or an area name. [get_target_hint()]")
	var/found = resolve_target(viewer, query)
	if(!istext(found))
		return scan_thing(found)
	var/list/areas = get_visible_areas(viewer)
	var/list/area_matches = find_matches(assoc_to_keys(areas), query)
	if(length(area_matches) == 1)
		return scan_area(areas[area_matches[1]])
	if(length(area_matches) > 1)
		return error("\"[query]\" matches several areas: [describe_candidates(area_matches)]. Use a longer or exact area name.")
	return error("[found] Areas you can see: [describe_candidates(assoc_to_keys(areas))].")

/// Returns the gas mixture or list of mixtures an analyzer would read from the thing, or null. Safe for a pipe that has no network yet.
/datum/ai_api_tool/awareness/engineering/atmos_scan/proc/get_analyzable_air(atom/thing)
	if(istype(thing, /obj/machinery/atmospherics/pipe))
		var/obj/machinery/atmospherics/pipe/pipe = thing
		return pipe.air_temporary || pipe.parent?.air
	return thing.return_analyzable_air()

/// Returns the reading of a thing: one line per gas mixture, labelled by port for a device with several.
/datum/ai_api_tool/awareness/engineering/atmos_scan/proc/scan_thing(atom/thing)
	if(istype(thing, /obj/machinery/airalarm))
		var/obj/machinery/airalarm/alarm = thing
		return scan_area(alarm.my_area || get_area(alarm))
	var/mixture = get_analyzable_air(thing)
	if(!mixture)
		return error("[thing.name] holds no gas right now (a pipe that is not part of a network has none). Scan a connected pipe or device instead.")
	if(!islist(mixture))
		return success("[thing.name]: [describe_mix(mixture)]")
	var/list/airs = mixture
	var/list/nodes
	if(istype(thing, /obj/machinery/atmospherics))
		var/obj/machinery/atmospherics/machine = thing
		nodes = machine.nodes
	var/list/lines = list("[thing.name], [length(airs)] ports:")
	for(var/i in 1 to length(airs))
		var/node = i <= length(nodes) ? nodes[i] : null
		lines += "port [i] ([describe_node_side(thing, node)]): [describe_mix(airs[i])]"
	return success(lines.Join("\n"))

/// Returns the reading of the air alarm of an area, with the readings it flags as out of range.
/datum/ai_api_tool/awareness/engineering/atmos_scan/proc/scan_area(area/scanned)
	var/obj/machinery/airalarm/alarm = find_air_alarm(scanned)
	if(!alarm)
		return error("The area \"[scanned.name]\" has no air alarm to read. Scan a pipe, vent or canister there instead.")
	if(alarm.machine_stat & (NOPOWER | BROKEN))
		return error("The air alarm in \"[scanned.name]\" has no power or is broken, so it shows nothing. Scan a vent, pipe or canister there instead.")
	if(alarm.aidisabled || alarm.shorted)
		return error("The air alarm in \"[scanned.name]\" is cut off from silicons (AI control disabled or shorted). Scan a vent, pipe or canister there instead.")
	var/datum/gas_mixture/environment = alarm.get_enviroment()
	if(!environment)
		return error("The air alarm in \"[scanned.name]\" has no air to read.")
	var/list/lines = list("[scanned.name] air alarm: [describe_mix(environment)]")
	var/list/flagged = list_out_of_range(alarm, environment)
	lines += "Alarm level [alarm_level_text(alarm.danger_level)]. [length(flagged) ? "Out of range: [english_list(flagged)]." : "All readings in range."]"
	return success(lines.Join("\n"))

/// Returns the first air alarm in the area, or null.
/datum/ai_api_tool/awareness/engineering/atmos_scan/proc/find_air_alarm(area/scanned)
	for(var/obj/machinery/airalarm/alarm as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/airalarm))
		if((alarm.my_area || get_area(alarm)) == scanned)
			return alarm
	return null

/// Returns the readings the alarm's thresholds flag, as "name (warning or hazard)" texts.
/datum/ai_api_tool/awareness/engineering/atmos_scan/proc/list_out_of_range(obj/machinery/airalarm/alarm, datum/gas_mixture/environment)
	var/list/flagged = list()
	var/pressure = environment.return_pressure()
	flag_reading(flagged, "pressure", alarm.tlv_collection["pressure"], pressure)
	flag_reading(flagged, "temperature", alarm.tlv_collection["temperature"], environment.temperature)
	var/total_moles = environment.total_moles()
	if(total_moles <= 0)
		return flagged
	var/list/cached_gas_name = GAS_META[META_GAS_NAME]
	for(var/gas_path, moles in environment.moles)
		flag_reading(flagged, cached_gas_name[gas_path], alarm.tlv_collection[gas_path], moles / total_moles * pressure)
	return flagged

/// Adds a text to flagged if the threshold (which may be missing) calls the value dangerous.
/datum/ai_api_tool/awareness/engineering/atmos_scan/proc/flag_reading(list/flagged, label, datum/tlv/threshold, value)
	var/level = threshold?.check_value(value)
	if(level)
		flagged += "[label] ([alarm_level_text(level)])"

/// Returns the word for an air alarm danger level.
/datum/ai_api_tool/awareness/engineering/atmos_scan/proc/alarm_level_text(level)
	switch(level)
		if(AIR_ALARM_ALERT_HAZARD)
			return "hazard"
		if(AIR_ALARM_ALERT_WARNING)
			return "warning"
	return "none"
