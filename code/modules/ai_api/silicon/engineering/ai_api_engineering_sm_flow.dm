/// Steps 1 to 5 of the checklist: the crystal, the coolant source, the valves, the loop pumps and the freezers.

/// Step 1: the crystal exists, is intact and is not already delaminating.
/datum/ai_api_sm_checker/proc/check_crystal()
	var/obj/machinery/power/supermatter_crystal/crystal = engine.crystal
	var/integrity = round(crystal.get_integrity_percent(), AI_API_ENG_ROUND)
	var/status = AI_API_SM_DONE
	var/list/fixes = list()
	if(crystal.final_countdown || integrity < AI_API_SM_INTEGRITY_OK)
		status = AI_API_SM_WARNING
		fixes += "Integrity is not full: read supermatter_emergency before starting anything."
	if(!length(engine.vents) && !length(engine.scrubbers))
		status = AI_API_SM_MISSING
		fixes += "No vent or scrubber opens into the crystal's room on a pipe network. The engine's pipes may be unbuilt or cut: look at the chamber with camera_goto and ask engineers to fix the pipes."
	return new /datum/ai_api_sm_step("Crystal and chamber", status, "integrity [integrity]%, [length(engine.vents)] coolant vents and [length(engine.scrubbers)] scrubbers in the room.", fixes)

/// Step 2: coolant canisters sit on connectors, hold gas and have their valve open.
/datum/ai_api_sm_checker/proc/check_coolant_source()
	var/list/connectors = engine.get_devices(/obj/machinery/atmospherics/components/unary/portables_connector)
	var/list/fixes = list()
	var/list/ready = list()
	var/list/closed = list()
	var/list/empty_cans = list()
	var/list/unfilled = list()
	for(var/obj/machinery/atmospherics/components/unary/portables_connector/connector as anything in connectors)
		var/obj/machinery/portable_atmospherics/canister/can = connector.connected_device
		if(!istype(can))
			unfilled += connector
		else if(can.air_contents.total_moles() <= 0)
			empty_cans += can
		else if(!can.valve_open)
			closed += can
		else
			ready += can
	for(var/obj/machinery/portable_atmospherics/canister/can as anything in closed)
		fixes += fix_hands(can, "Open the valve of [where(can)]")
	for(var/obj/machinery/portable_atmospherics/canister/can as anything in empty_cans)
		fixes += "[where(can)] is empty: ask crew or atmospherics to swap in a full nitrogen canister."
	for(var/obj/machinery/atmospherics/components/unary/portables_connector/connector as anything in unfilled)
		fixes += "[where(connector)] has no canister: ask crew to wrench a nitrogen canister onto it."
	var/detail = "[length(ready)] of [length(connectors)] canister connectors have gas with the valve open[length(ready) ? " ([list_where(ready)])" : ""]."
	if(!length(connectors))
		return new /datum/ai_api_sm_step("Coolant source", AI_API_SM_WARNING, "no canister connectors on the engine's pipes: the coolant must come from the station atmos feed pumps.", fixes)
	return new /datum/ai_api_sm_step("Coolant source", length(ready) ? (length(fixes) ? AI_API_SM_WARNING : AI_API_SM_DONE) : AI_API_SM_MISSING, detail, fixes)

/// Step 3: the valves of the loop are open. Bypass and supplemental valves are meant to stay closed.
/datum/ai_api_sm_checker/proc/check_valves()
	var/list/shut_loop = list()
	var/list/shut_other = list()
	var/valve_count = 0
	for(var/obj/machinery/atmospherics/components/binary/valve/valve as anything in engine.get_devices(/obj/machinery/atmospherics/components/binary/valve))
		valve_count++
		if(valve.on || engine.touches_radiator(valve))
			continue
		if(findtext(valve.name, "loop") && !findtext(valve.name, "bypass") && !findtext(valve.name, "supplemental"))
			shut_loop += valve
		else
			shut_other += valve
	var/list/fixes = list()
	for(var/obj/machinery/atmospherics/components/binary/valve/valve as anything in shut_loop)
		fixes += istype(valve, /obj/machinery/atmospherics/components/binary/valve/digital) ? fix_click(valve, "Open [where(valve)]") : fix_hands(valve, "Open [where(valve)]")
	var/detail = "[valve_count] valves on the loop, [length(shut_loop)] loop valves closed."
	if(length(shut_other))
		detail += " Closed on purpose (bypass or supplemental cooling): [list_where(shut_other)]."
	return new /datum/ai_api_sm_step("Loop valves", length(shut_loop) ? AI_API_SM_MISSING : AI_API_SM_DONE, detail, fixes)

/// Returns the problem of a pump (off, unpowered, bad pressure, empty input), or null if it works.
/datum/ai_api_sm_checker/proc/get_pump_problem(obj/machinery/atmospherics/components/binary/pump)
	if(!pump.is_operational)
		return "has no power (check its APC)"
	if(!pump.on)
		return "OFF"
	var/datum/pipenet/input = pump.parents[1]
	if(!input || input.air.total_moles() <= 0)
		return "on but its input pipe is empty (nothing upstream is feeding it)"
	if(istype(pump, /obj/machinery/atmospherics/components/binary/pump))
		var/obj/machinery/atmospherics/components/binary/pump/pressure_pump = pump
		if(pressure_pump.target_pressure < AI_API_SM_PUMP_MIN_PRESSURE || pressure_pump.target_pressure > AI_API_SM_PUMP_MAX_PRESSURE)
			return "on but target [round(pressure_pump.target_pressure)] kPa is outside [AI_API_SM_PUMP_MIN_PRESSURE]-[AI_API_SM_PUMP_MAX_PRESSURE] kPa"
	return null

/// Describes a list of pumps as a step: the working ones and the broken ones with their fixes. Optional pumps are only listed.
/datum/ai_api_sm_checker/proc/pump_step(step_name, list/pumps, empty_text, list/optional = list())
	if(!length(pumps))
		return new /datum/ai_api_sm_step(step_name, AI_API_SM_MISSING, empty_text)
	var/list/fixes = list()
	var/list/working = list()
	var/list/problems = list()
	var/off_count = 0
	for(var/obj/machinery/atmospherics/components/binary/pump as anything in pumps)
		var/problem = get_pump_problem(pump)
		if(!problem)
			working += pump
			continue
		problems += "[where(pump)] [problem]"
		if(!pump.on)
			off_count++
			fixes += fix_power(pump, "Turn on [where(pump)]")
		else if(pump.is_operational)
			fixes += "[where(pump)]: [problem]. Fix the source (canister valve) or set its pressure with interface_action action pressure (params pressure)."
	var/detail = "[length(working)] of [length(pumps)] working[length(working) ? " ([list_where(working)])" : ""]."
	if(length(problems))
		detail += " Not working: [english_list(problems.Copy(1, min(length(problems), AI_API_SM_MAX_LISTED) + 1))]."
	if(length(optional))
		detail += " Optional, not needed while the canisters last: [list_where(optional)]."
	var/status = AI_API_SM_DONE
	if(length(problems))
		status = off_count ? AI_API_SM_MISSING : AI_API_SM_WARNING
	return new /datum/ai_api_sm_step(step_name, status, detail, fixes)

/// Step 4: the pumps that push coolant into the chamber's vents are on.
/datum/ai_api_sm_checker/proc/check_loop_pumps()
	var/list/canister_pumps = list()
	var/list/atmos_pumps = list()
	for(var/obj/machinery/atmospherics/components/binary/pump as anything in engine.get_loop_pumps())
		if(findtext(pump.name, "bypass"))
			continue
		if(engine.has_canister(pump.parents[1]))
			canister_pumps += pump
		else
			atmos_pumps += pump
	if(!length(canister_pumps))
		return pump_step("Loop pumps", atmos_pumps, "no pump found between the coolant source and the vents. Use pipe_network on a coolant vent to see the loop.")
	return pump_step("Loop pumps", canister_pumps, "", atmos_pumps)

/// Step 5: the freezers are on and set to cool.
/datum/ai_api_sm_checker/proc/check_freezers()
	var/list/machines = engine.get_devices(/obj/machinery/atmospherics/components/unary/thermomachine)
	if(!length(machines))
		return new /datum/ai_api_sm_step("Freezers", AI_API_SM_MISSING, "no thermomachine is on the engine's pipes.")
	var/list/working = list()
	var/list/fixes = list()
	var/list/problems = list()
	for(var/obj/machinery/atmospherics/components/unary/thermomachine/machine as anything in machines)
		if(!machine.is_operational)
			problems += "[where(machine)] has no power"
		else if(!machine.on)
			problems += "[where(machine)] OFF"
			fixes += fix_power(machine, "Turn on [where(machine)]")
		else if(!istype(machine, /obj/machinery/atmospherics/components/unary/thermomachine/freezer) || machine.target_temperature > AI_API_SM_COOLING_TARGET_MAX)
			problems += "[where(machine)] on but target [round(machine.target_temperature)] K does not cool"
			fixes += "[where(machine)]: set the target with interface_action action target to its minimum ([round(machine.min_temperature)] K). A heater cannot cool: use a freezer."
		else
			working += machine
	var/detail = "[length(working)] of [length(machines)] cooling[length(working) ? " ([list_where(working)])" : ""]."
	if(length(problems))
		detail += " Not cooling: [english_list(problems.Copy(1, min(length(problems), AI_API_SM_MAX_LISTED) + 1))]."
	return new /datum/ai_api_sm_step("Freezers", length(problems) ? AI_API_SM_MISSING : AI_API_SM_DONE, detail, fixes)
