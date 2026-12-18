// What the air_alarm tool says about the devices it worked on: one line each, with the handle to refer to it by.

/// Returns the line that tells the state of a vent.
/datum/ai_api_tool/awareness/interface/air_alarm/proc/describe_vent(obj/machinery/atmospherics/components/unary/vent_pump/vent, datum/ai_api_handle_table/handles)
	var/list/checks = list()
	if(vent.pressure_checks & ATMOS_INTERNAL_BOUND)
		checks += "internal"
	if(vent.pressure_checks & ATMOS_EXTERNAL_BOUND)
		checks += "external"
	var/direction = vent.pump_direction == ATMOS_DIRECTION_RELEASING ? "releasing" : "siphoning"
	return "[ai_api_handle_tag(handles, vent)] vent [ai_api_coord_text(vent)]: [vent.on ? "ON" : "OFF"], [direction], checks [length(checks) ? checks.Join("+") : "none"], internal target [round(vent.internal_pressure_bound, 0.1)] kPa, external target [round(vent.external_pressure_bound, 0.1)] kPa"

/// Returns the line that tells the state of a scrubber.
/datum/ai_api_tool/awareness/interface/air_alarm/proc/describe_scrubber(obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber, datum/ai_api_handle_table/handles)
	var/mode = scrubber.scrubbing == ATMOS_DIRECTION_SCRUBBING ? "scrubbing" : "siphoning everything"
	return "[ai_api_handle_tag(handles, scrubber)] scrubber [ai_api_coord_text(scrubber)]: [scrubber.on ? "ON" : "OFF"], [mode], widenet [scrubber.widenet ? "on" : "off"], filters [describe_filters(scrubber)]"

/// Returns the gases a scrubber filters in few words: "all gases", "all except n2, o2", "none" or a list.
/datum/ai_api_tool/awareness/interface/air_alarm/proc/describe_filters(obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber)
	var/list/gas_ids = GLOB.meta_gas_info[META_GAS_ID]
	var/list/filtered = list()
	var/list/unfiltered = list()
	for(var/gas_path, gas_id in gas_ids)
		if(gas_path in scrubber.filter_types)
			filtered += gas_id
		else
			unfiltered += gas_id
	if(!length(unfiltered))
		return "all gases"
	if(!length(filtered))
		return "none"
	if(length(filtered) > length(unfiltered))
		return "all except [list_gas_ids(unfiltered)]"
	return list_gas_ids(filtered)

/// Returns the ids joined, with a count in place of a long list.
/datum/ai_api_tool/awareness/interface/air_alarm/proc/list_gas_ids(list/ids)
	if(length(ids) > AI_API_AIR_ALARM_MAX_LISTED_GASES)
		return "[length(ids)] gases"
	return ids.Join(", ")

/// Returns the lines of the devices, one each, capped.
/datum/ai_api_tool/awareness/interface/air_alarm/proc/describe_devices(list/vents, list/scrubbers, datum/ai_api_handle_table/handles)
	var/list/lines = list()
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in vents)
		lines += describe_vent(vent, handles)
	for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber as anything in scrubbers)
		lines += describe_scrubber(scrubber, handles)
	if(length(lines) > AI_API_AIR_ALARM_MAX_LINES)
		var/hidden = length(lines) - AI_API_AIR_ALARM_MAX_LINES
		lines.Cut(AI_API_AIR_ALARM_MAX_LINES + 1)
		lines += "...and [hidden] more devices: name some with devices to see them."
	return lines
