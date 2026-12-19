/**
 * Finds the area-wide machines (APC, air alarm) of an area by the area's name, wherever the eye is.
 * Shared by the interface tools and air_alarm, so a model that names "Engineering" needs no search first.
 */

/// Returns the area whose settings the device controls: the room of an air alarm's sensor, else the device's own.
/datum/ai_api_tool/awareness/proc/get_device_area(obj/machinery/device)
	var/obj/machinery/airalarm/alarm = device
	if(istype(alarm) && alarm.connected_sensor)
		return get_area(alarm.connected_sensor)
	return get_area(device)

/// Returns the devices of the given types whose area name matches the query (loosely, as cyborg_move_to matches area names; a trailing "(x,y)" is ignored), as a flat list.
/datum/ai_api_tool/awareness/proc/find_devices_by_area(query, list/device_types)
	var/list/by_area = list()
	for(var/device_type in device_types)
		for(var/obj/machinery/device as anything in SSmachines.get_machines_by_type_and_subtypes(device_type))
			var/area/device_area = QDELETED(device) ? null : get_device_area(device)
			if(!device_area)
				continue
			if(!by_area[device_area.name])
				by_area[device_area.name] = list()
			by_area[device_area.name] += device
	var/list/found = list()
	for(var/area_name in ai_api_best_area_name_matches(assoc_to_keys(by_area), query))
		found += by_area[area_name]
	return found

/// Returns the devices as "name #handle (area)", capped, for an error that asks the model to pick one.
/datum/ai_api_tool/awareness/proc/describe_area_devices(datum/ai_api_brain/brain, list/devices)
	var/datum/ai_api_handle_table/handles = brain.get_handles()
	var/list/shown = list()
	for(var/i in 1 to min(length(devices), AI_API_AWARE_MAX_CANDIDATES))
		var/obj/machinery/device = devices[i]
		var/area/device_area = get_device_area(device)
		shown += "[device.name] [ai_api_handle_tag(handles, device)] ([device_area.name])"
	return english_list(shown)
