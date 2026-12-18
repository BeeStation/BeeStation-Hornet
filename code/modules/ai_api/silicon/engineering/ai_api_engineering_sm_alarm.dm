/// Steps 9 and 10 of the checklist: the chamber's air alarm, which sets its vents and scrubbers.

/// Returns the air alarm that controls a vent or scrubber, or null.
/datum/ai_api_sm_checker/proc/find_alarm(obj/machinery/atmospherics/components/unary/device)
	var/area/device_area = get_area(device)
	for(var/obj/machinery/airalarm/alarm as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/airalarm))
		if((alarm.my_area || get_area(alarm)) == device_area)
			return alarm
	return null

/// Returns the line that says how to use an air alarm's settings, naming the alarm and its place.
/datum/ai_api_sm_checker/proc/alarm_hint(obj/machinery/airalarm/alarm)
	if(!alarm)
		return "No air alarm controls them: ask engineers to build one."
	var/command = for_cyborg ? "cyborg_open_interface" : "open_interface"
	var/action = for_cyborg ? "cyborg_interface_action" : "interface_action"
	return "The air alarm is \"[alarm.name]\" ([alarm.x],[alarm.y]): [for_cyborg ? "cyborg_move_to it" : "camera_goto \"[alarm.x],[alarm.y]\""], [command] to read each machine's refID, then [action] with params ref and val."

/// Step 9: the chamber vents are on, releasing, with internal pressure 0 and no external check, so they always emit gas.
/datum/ai_api_sm_checker/proc/check_alarm_vents()
	var/list/fixes = list()
	var/list/wrong = list()
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in engine.vents)
		var/list/problems = list()
		var/checks = vent.pressure_checks
		if(!vent.on)
			problems += "off (action power, val 1)"
		if(vent.pump_direction != ATMOS_DIRECTION_RELEASING)
			problems += "siphoning (action direction, val [ATMOS_DIRECTION_RELEASING])"
		if(!(checks & ATMOS_INTERNAL_BOUND))
			problems += "internal check off (action incheck, val [checks])"
			checks ^= ATMOS_INTERNAL_BOUND
		if(checks & ATMOS_EXTERNAL_BOUND)
			problems += "external check on (action excheck, val [checks])"
		if(vent.internal_pressure_bound != 0)
			problems += "internal pressure [round(vent.internal_pressure_bound)] (action reset_internal_pressure)"
		if(length(problems))
			wrong += "[where(vent)]: [problems.Join(", ")]"
	if(!length(engine.vents))
		return new /datum/ai_api_sm_step("Alarm vents", AI_API_SM_MISSING, "no coolant vent in the chamber.")
	if(length(wrong))
		fixes += alarm_hint(find_alarm(engine.vents[1]))
		fixes += "Do the actions in the order listed for each vent, with params ref set to that vent's refID."
	var/detail = length(wrong) ? "[length(wrong)] of [length(engine.vents)] vents wrong, they need internal pressure 0 so they always emit: [english_list(wrong.Copy(1, min(length(wrong), AI_API_SM_MAX_LISTED) + 1), nothing_text = "")]." : "all [length(engine.vents)] vents are on, releasing, internal pressure 0."
	return new /datum/ai_api_sm_step("Alarm vents", length(wrong) ? AI_API_SM_MISSING : AI_API_SM_DONE, detail, fixes)

/// Returns the gas ids a scrubber still has to take, as text, or "" if it takes every gas.
/datum/ai_api_sm_checker/proc/get_missing_gases(obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber)
	var/list/gas_ids = GLOB.meta_gas_info[META_GAS_ID]
	var/list/missing = list()
	for(var/gas_path in gas_ids)
		if(!(gas_path in scrubber.filter_types))
			missing += gas_ids[gas_path]
	return missing.Join(", ")

/// Step 10: the chamber scrubbers are on, scrubbing every gas, with extended range off.
/datum/ai_api_sm_checker/proc/check_alarm_scrubbers()
	if(!length(engine.scrubbers))
		return new /datum/ai_api_sm_step("Alarm scrubbers", AI_API_SM_MISSING, "no scrubber in the chamber.")
	var/list/wrong = list()
	for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber as anything in engine.scrubbers)
		var/list/problems = list()
		if(!scrubber.on)
			problems += "off (action power, val 1)"
		if(scrubber.scrubbing != ATMOS_DIRECTION_SCRUBBING)
			problems += "siphoning (action scrubbing, val 1)"
		if(scrubber.widenet)
			problems += "extended range on (action widenet, val 0)"
		var/missing = get_missing_gases(scrubber)
		if(missing)
			problems += "not taking gases (action toggle_filter, val each of: [missing])"
		if(length(problems))
			wrong += "[where(scrubber)]: [problems.Join(", ")]"
	var/list/fixes = list()
	if(length(wrong))
		fixes += alarm_hint(find_alarm(engine.scrubbers[1]))
		fixes += "toggle_filter flips one gas per call: only call it for the gases listed, then read the interface again."
	var/detail = length(wrong) ? "[length(wrong)] of [length(engine.scrubbers)] scrubbers wrong, they must take all gases with extended range off: [english_list(wrong.Copy(1, min(length(wrong), AI_API_SM_MAX_LISTED) + 1), nothing_text = "")]." : "all [length(engine.scrubbers)] scrubbers are on and take every gas, extended range off."
	return new /datum/ai_api_sm_step("Alarm scrubbers", length(wrong) ? AI_API_SM_MISSING : AI_API_SM_DONE, detail, fixes)
