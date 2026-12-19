/// Steps 12 and 13 of the checklist: the chamber's air alarm, which sets its vents and scrubbers. It is the last setup before the emitters and waits for coolant.

/// Why the chamber air alarm must wait.
#define AI_API_SM_ALARM_WAIT_TEXT "Do not set the chamber air alarm until coolant flows, or chamber pressure drops and the crystal breaks."

/// Returns whether coolant is flowing: the source holds gas, the loop valves are open, the injection pumps run and the bypass is off, and the loop pipes hold nitrogen.
/datum/ai_api_sm_checker/proc/is_coolant_flowing()
	if(!isnull(coolant_flowing))
		return coolant_flowing
	coolant_flowing = FALSE
	for(var/datum/ai_api_sm_step/step as anything in list(check_coolant_source(), check_valves(), check_loop_pumps(), check_bypass()))
		if(step.status != AI_API_SM_DONE)
			return coolant_flowing
	coolant_flowing = engine.get_loop_nitrogen() > 0
	return coolant_flowing

/// Returns the step, turned into a WAIT without fixes if it is MISSING while coolant does not flow.
/datum/ai_api_sm_checker/proc/hold_for_coolant(datum/ai_api_sm_step/step)
	if(step.status != AI_API_SM_MISSING || is_coolant_flowing())
		return step
	return new /datum/ai_api_sm_step(step.name, AI_API_SM_WAIT, "[AI_API_SM_ALARM_WAIT_TEXT] ([step.detail])")

/// Returns the air alarm that controls a vent or scrubber, or null.
/datum/ai_api_sm_checker/proc/find_alarm(obj/machinery/atmospherics/components/unary/device)
	var/area/device_area = get_area(device)
	for(var/obj/machinery/airalarm/alarm as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/airalarm))
		if((alarm.my_area || get_area(alarm)) == device_area)
			return alarm
	return null

/// Returns the line that says how to fix a chamber air alarm's vents or scrubbers with the air_alarm tool, naming the alarm and its place.
/datum/ai_api_sm_checker/proc/alarm_hint(obj/machinery/airalarm/alarm, settings)
	if(!alarm)
		return "No air alarm controls them: ask engineers to build one."
	if(for_cyborg)
		return "Air alarm \"[alarm.name]\" ([alarm.x],[alarm.y]): cyborg_move_to it, then cyborg_open_interface and set each machine with cyborg_interface_action."
	return "Air alarm \"[alarm.name]\" [ai_api_handle_tag(handles, alarm)] ([alarm.x],[alarm.y]): air_alarm target \"[handles?.issue(alarm) || alarm.name]\" [settings]"

/// Step 12: the chamber vents are on, releasing, with internal pressure 0 and no external check, so they always emit gas.
/datum/ai_api_sm_checker/proc/check_alarm_vents()
	var/list/fixes = list()
	var/list/wrong = list()
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in engine.vents)
		var/list/problems = list()
		var/checks = vent.pressure_checks
		if(!vent.on)
			problems += "off"
		if(vent.pump_direction != ATMOS_DIRECTION_RELEASING)
			problems += "siphoning"
		if(!(checks & ATMOS_INTERNAL_BOUND))
			problems += "internal check off"
			checks ^= ATMOS_INTERNAL_BOUND
		if(checks & ATMOS_EXTERNAL_BOUND)
			problems += "external check on"
		if(vent.internal_pressure_bound != 0)
			problems += "internal pressure [round(vent.internal_pressure_bound)]"
		if(length(problems))
			wrong += "[where(vent)]: [problems.Join(", ")]"
	if(!length(engine.vents))
		return new /datum/ai_api_sm_step("Alarm vents", AI_API_SM_MISSING, "no coolant vent in the chamber.")
	if(length(wrong))
		fixes += alarm_hint(find_alarm(engine.vents[1]), "vents {checks:\"internal\", internal_target:0}")
	var/detail = length(wrong) ? "[length(wrong)] of [length(engine.vents)] vents wrong, they need internal pressure 0 so they always emit: [english_list(wrong.Copy(1, min(length(wrong), AI_API_SM_MAX_LISTED) + 1), nothing_text = "")]." : "all [length(engine.vents)] vents are on, releasing, internal pressure 0."
	return hold_for_coolant(new /datum/ai_api_sm_step("Alarm vents", length(wrong) ? AI_API_SM_MISSING : AI_API_SM_DONE, detail, fixes))

/// Returns the gas ids a scrubber still has to take, as text, or "" if it takes every gas.
/datum/ai_api_sm_checker/proc/get_missing_gases(obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber)
	var/list/gas_ids = GLOB.meta_gas_info[META_GAS_ID]
	var/list/missing = list()
	for(var/gas_path in gas_ids)
		if(!(gas_path in scrubber.filter_types))
			missing += gas_ids[gas_path]
	return missing.Join(", ")

/// Step 13: the chamber scrubbers are on, scrubbing every gas, with extended range off.
/datum/ai_api_sm_checker/proc/check_alarm_scrubbers()
	if(!length(engine.scrubbers))
		return new /datum/ai_api_sm_step("Alarm scrubbers", AI_API_SM_MISSING, "no scrubber in the chamber.")
	var/list/wrong = list()
	for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber as anything in engine.scrubbers)
		var/list/problems = list()
		if(!scrubber.on)
			problems += "off"
		if(scrubber.scrubbing != ATMOS_DIRECTION_SCRUBBING)
			problems += "siphoning"
		if(scrubber.widenet)
			problems += "extended range on"
		var/missing = get_missing_gases(scrubber)
		if(missing)
			problems += "not taking: [missing]"
		if(length(problems))
			wrong += "[where(scrubber)]: [problems.Join(", ")]"
	var/list/fixes = list()
	if(length(wrong))
		fixes += alarm_hint(find_alarm(engine.scrubbers[1]), "scrubbers {gases:\"all\", widenet:false}")
	var/detail = length(wrong) ? "[length(wrong)] of [length(engine.scrubbers)] scrubbers wrong, they must take all gases with extended range off: [english_list(wrong.Copy(1, min(length(wrong), AI_API_SM_MAX_LISTED) + 1), nothing_text = "")]." : "all [length(engine.scrubbers)] scrubbers are on and take every gas, extended range off."
	return hold_for_coolant(new /datum/ai_api_sm_step("Alarm scrubbers", length(wrong) ? AI_API_SM_MISSING : AI_API_SM_DONE, detail, fixes))

#undef AI_API_SM_ALARM_WAIT_TEXT
