/// Steps 9 to 15 of the checklist: the waste pumps, the filters, the chamber air, (the chamber air alarm, in sm_alarm), the emitters and the crystal's vitals.

/// Gases the chamber must not hold much of, by path.
GLOBAL_LIST_INIT(ai_api_sm_hazard_gases, list(/datum/gas/plasma, /datum/gas/tritium, /datum/gas/carbon_dioxide, /datum/gas/water_vapor, /datum/gas/bz, /datum/gas/nitrium))

/// Step 9: the pumps that pull waste gas out of the chamber toward the filters are on.
/datum/ai_api_sm_checker/proc/check_waste_pumps()
	var/list/pumps = engine.get_waste_pumps()
	if(!length(pumps))
		return new /datum/ai_api_sm_step("Waste pumps", AI_API_SM_DONE, "no separate waste pump: the scrubbers' pipes feed the filters directly.")
	return pump_step("Waste pumps", pumps, "")

/// Step 10: each filter is on, set to nitrogen only, and has its outputs connected.
/datum/ai_api_sm_checker/proc/check_filters()
	var/list/filters = engine.get_devices(/obj/machinery/atmospherics/components/trinary/filter)
	if(!length(filters))
		return new /datum/ai_api_sm_step("Filters", AI_API_SM_MISSING, "no gas filter is on the engine's pipes.")
	var/nitrogen_id = GAS_META[META_GAS_ID][/datum/gas/nitrogen]
	var/list/wrong = list()
	var/list/fixes = list()
	for(var/obj/machinery/atmospherics/components/trinary/filter/filter as anything in filters)
		var/list/problems = list()
		if(!filter.is_operational)
			problems += "no power"
		else if(!filter.on)
			problems += "OFF"
			fixes += fix_power(filter, "Turn on [where(filter)]")
		if(!(/datum/gas/nitrogen in filter.filter_type))
			problems += "not set to nitrogen"
			fixes += "[where(filter)]: interface_action target \"[target_name(filter)]\" action toggle_filter params {val:\"[nitrogen_id]\"} (it flips: only while nitrogen is not set)."
		else if(length(filter.filter_type) > 1)
			problems += "also filters other gases"
			var/list/gas_ids = GLOB.meta_gas_info[META_GAS_ID]
			for(var/gas_path in filter.filter_type - /datum/gas/nitrogen)
				fixes += "[where(filter)]: interface_action target \"[target_name(filter)]\" action toggle_filter params {val:\"[gas_ids[gas_path]]\"} removes [gas_ids[gas_path]]."
		if(!filter.nodes[2] || !filter.nodes[3])
			problems += "an output pipe is not connected"
		if(length(problems))
			wrong += "[where(filter)]: [problems.Join(", ")]"
	var/detail = length(wrong) ? "[english_list(wrong.Copy(1, min(length(wrong), AI_API_SM_MAX_LISTED) + 1), nothing_text = "")]." : "[length(filters)] filters on, set to nitrogen."
	return new /datum/ai_api_sm_step("Filters", length(wrong) ? AI_API_SM_MISSING : AI_API_SM_DONE, detail, fixes)

/// Step 11: the chamber's pressure is sane and its gas is not full of fuel or waste gases.
/datum/ai_api_sm_checker/proc/check_chamber_air()
	var/datum/gas_mixture/air = engine.crystal.loc?.return_air()
	if(!air || air.total_moles() <= 0)
		return new /datum/ai_api_sm_step("Chamber air", AI_API_SM_WARNING, "the chamber is empty: no coolant has arrived yet.")
	var/total = air.total_moles()
	var/pressure = air.return_pressure()
	var/list/hazards = list()
	var/list/cached_gas_name = GAS_META[META_GAS_NAME]
	for(var/gas_path in GLOB.ai_api_sm_hazard_gases)
		if(air.moles[gas_path] / total >= AI_API_SM_GAS_PRESENT)
			hazards += "[cached_gas_name[gas_path]] [round(air.moles[gas_path] / total * 100, AI_API_ENG_ROUND)]%"
	var/list/fixes = list()
	var/status = AI_API_SM_DONE
	if(length(hazards))
		status = AI_API_SM_WARNING
		fixes += "Hazard gases in the chamber: [english_list(hazards)]. Make sure the scrubbers take all gases and the waste pumps are on."
	if(pressure > AI_API_SM_CHAMBER_MAX_PRESSURE)
		status = AI_API_SM_WARNING
		fixes += "Pressure is high: lower the injection pumps' pressure (interface_action action pressure) or turn the canister pumps off once the loop holds enough nitrogen."
	return new /datum/ai_api_sm_step("Chamber air", status, "[round(pressure, AI_API_ENG_ROUND)] kPa, [round(air.temperature, AI_API_ENG_ROUND)] K, nitrogen [round(air.moles[/datum/gas/nitrogen] / total * 100, AI_API_ENG_ROUND)]%.", fixes)

/// Step 14: the emitters are on, but only once every step before them is DONE.
/datum/ai_api_sm_checker/proc/check_emitters()
	var/list/emitters = list()
	for(var/obj/machinery/power/emitter/emitter in range(AI_API_SM_ENGINE_RANGE, engine.crystal))
		if(emitter.welded)
			emitters += emitter
	if(!length(emitters))
		return new /datum/ai_api_sm_step("Emitters", AI_API_SM_WARNING, "no welded emitter near the crystal.")
	var/blocked = FALSE
	for(var/datum/ai_api_sm_step/step as anything in steps)
		if(step.status == AI_API_SM_MISSING || step.status == AI_API_SM_WAIT)
			blocked = TRUE
	var/list/active = list()
	var/list/idle = list()
	for(var/obj/machinery/power/emitter/emitter as anything in emitters)
		if(emitter.active)
			active += emitter
		else
			idle += emitter
	var/detail = "[length(active)] of [length(emitters)] on."
	var/list/fixes = list()
	if(blocked)
		if(length(active))
			for(var/obj/machinery/power/emitter/emitter as anything in active)
				fixes += fix_click(emitter, "Switch OFF [where(emitter)] until the earlier steps are DONE")
			return new /datum/ai_api_sm_step("Emitters", AI_API_SM_WARNING, "[detail] They are on before the setup is complete.", fixes)
		return new /datum/ai_api_sm_step("Emitters", AI_API_SM_WARNING, "[detail] Hold: do not start them until every earlier step is DONE.")
	for(var/obj/machinery/power/emitter/emitter as anything in idle)
		fixes += fix_click(emitter, "Switch on [where(emitter)] (start with one or two)")
	return new /datum/ai_api_sm_step("Emitters", length(active) ? AI_API_SM_DONE : AI_API_SM_MISSING, detail, fixes)

/// Step 15: the crystal's temperature, power and integrity are inside safe limits.
/datum/ai_api_sm_checker/proc/check_vitals()
	var/obj/machinery/power/supermatter_crystal/crystal = engine.crystal
	var/temperature = crystal.absorbed_gasmix ? crystal.absorbed_gasmix.temperature : 0
	var/integrity = crystal.get_integrity_percent()
	var/list/problems = list()
	if(temperature > crystal.temp_limit * AI_API_SM_TEMP_WARN_SHARE)
		problems += "temperature near the limit"
	if(crystal.internal_energy > AI_API_SM_POWER_WARN)
		problems += "power high"
	if(integrity < AI_API_SM_INTEGRITY_OK)
		problems += "integrity low"
	var/detail = "temperature [round(temperature, AI_API_ENG_ROUND)] K of limit [round(crystal.temp_limit, AI_API_ENG_ROUND)] K, power [round(crystal.internal_energy)] of [AI_API_SM_POWER_WARN] safe, integrity [round(integrity, AI_API_ENG_ROUND)]%."
	if(!length(problems))
		return new /datum/ai_api_sm_step("Crystal vitals", AI_API_SM_DONE, detail)
	return new /datum/ai_api_sm_step("Crystal vitals", AI_API_SM_WARNING, "[english_list(problems)]: [detail]", list("Switch emitters off and read supermatter_emergency."))
