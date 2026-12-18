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

/// Step 2: the loop has coolant. A canister wrenched onto a connector feeds the pipes by itself, whatever its valve says (the valve vents to the air).
/datum/ai_api_sm_checker/proc/check_coolant_source()
	var/list/connectors = engine.get_devices(/obj/machinery/atmospherics/components/unary/portables_connector)
	var/list/full_cans = list()
	var/list/spent_cans = list()
	var/list/free_connectors = list()
	var/list/leaking = list()
	for(var/obj/machinery/atmospherics/components/unary/portables_connector/connector as anything in connectors)
		var/obj/machinery/portable_atmospherics/canister/can = connector.connected_device
		if(!istype(can))
			free_connectors += connector
			continue
		if(can.air_contents.total_moles() > 0)
			full_cans += can
		else
			spent_cans += can
		if(can.valve_open)
			leaking += can
	var/loop_nitrogen = round(engine.get_loop_nitrogen())
	var/loop_ready = loop_nitrogen >= AI_API_SM_LOOP_N2_MIN
	var/list/fixes = list()
	var/list/leak_fixes = list()
	for(var/obj/machinery/atmospherics/components/unary/portables_connector/connector as anything in free_connectors)
		fixes += "Wrench a full N2 canister onto connector [where(connector)] (crew or a cyborg hands; never use the canister valve)."
	for(var/obj/machinery/portable_atmospherics/canister/can as anything in leaking)
		leak_fixes += "[where(can)] has its valve open: that vents into the room air, not the pipes. Close it (cyborg_interface_action action valve, or crew)."
	var/detail = "[length(full_cans)] wrenched canisters hold gas ([list_where(full_cans)]), [length(spent_cans)] are drained, the loop pipes hold [loop_nitrogen] mol nitrogen. A wrenched canister feeds the pipes by itself."
	if(!length(connectors))
		return new /datum/ai_api_sm_step("Coolant source", AI_API_SM_WARNING, "no canister connectors on the engine's pipes: the coolant must come from the station atmos feed pumps.", fixes)
	if(length(full_cans) || loop_ready)
		return new /datum/ai_api_sm_step("Coolant source", length(leaking) ? AI_API_SM_WARNING : AI_API_SM_DONE, detail, leak_fixes)
	if(!length(free_connectors) && length(spent_cans))
		fixes += "Drained canister at [list_where(spent_cans)]: swap it for a full N2 canister wrenched onto the same connector."
	return new /datum/ai_api_sm_step("Coolant source", AI_API_SM_MISSING, detail, fixes + leak_fixes)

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

/// Returns the problem of a pump (off, unpowered, bad pressure, empty input), or null if it works. Injection pumps must run at max pressure.
/datum/ai_api_sm_checker/proc/get_pump_problem(obj/machinery/atmospherics/components/binary/pump, injection = FALSE)
	if(!pump.is_operational)
		return "has no power (check its APC)"
	if(!pump.on)
		return "OFF"
	var/obj/machinery/atmospherics/components/binary/pump/pressure_pump = pump
	var/is_pressure_pump = istype(pump, /obj/machinery/atmospherics/components/binary/pump)
	if(injection)
		if(is_pressure_pump && pressure_pump.target_pressure < AI_API_SM_INJECT_PRESSURE)
			return "on but target is [round(pressure_pump.target_pressure)] kPa, not max ([AI_API_SM_INJECT_PRESSURE])"
		return null
	var/datum/pipenet/input = pump.parents[1]
	if(!input || input.air.total_moles() <= 0)
		return "on but its input pipe is empty (nothing upstream is feeding it)"
	if(is_pressure_pump && (pressure_pump.target_pressure < AI_API_SM_PUMP_MIN_PRESSURE || pressure_pump.target_pressure > AI_API_SM_PUMP_MAX_PRESSURE))
		return "on but target [round(pressure_pump.target_pressure)] kPa is outside [AI_API_SM_PUMP_MIN_PRESSURE]-[AI_API_SM_PUMP_MAX_PRESSURE] kPa"
	return null

/// Describes a list of pumps as a step: the working ones and the broken ones with their fixes. Optional pumps are only listed. Injection pumps must be at max pressure.
/datum/ai_api_sm_checker/proc/pump_step(step_name, list/pumps, empty_text, list/optional = list(), injection = FALSE)
	if(!length(pumps))
		return new /datum/ai_api_sm_step(step_name, AI_API_SM_MISSING, empty_text)
	var/list/fixes = list()
	var/list/working = list()
	var/list/problems = list()
	var/off_count = 0
	for(var/obj/machinery/atmospherics/components/binary/pump as anything in pumps)
		var/problem = get_pump_problem(pump, injection)
		if(!problem)
			working += pump
			continue
		problems += "[where(pump)] [problem]"
		if(!pump.on)
			off_count++
			fixes += fix_power(pump, "Turn on [where(pump)]")
		else if(injection && pump.is_operational)
			fixes += fix_pressure(pump, "Max [where(pump)]", AI_API_SM_INJECT_PRESSURE)
		else if(pump.is_operational)
			fixes += "[where(pump)]: [problem]. Check what feeds it with pipe_network, or set its pressure with interface_action action pressure."
	var/detail = "[length(working)] of [length(pumps)] working[length(working) ? " ([list_where(working)])" : ""]."
	if(length(problems))
		detail += " Not working: [english_list(problems.Copy(1, min(length(problems), AI_API_SM_MAX_LISTED) + 1))]."
	if(length(optional))
		detail += " Optional, not needed while the canisters last: [list_where(optional)]."
	var/status = AI_API_SM_DONE
	if(length(problems))
		status = (off_count || injection) ? AI_API_SM_MISSING : AI_API_SM_WARNING
	return new /datum/ai_api_sm_step(step_name, status, detail, fixes)

/// Step 4: the pumps that inject canister gas into the loop are on and at max pressure.
/datum/ai_api_sm_checker/proc/check_loop_pumps()
	var/list/canister_pumps = list()
	var/list/atmos_pumps = list()
	for(var/obj/machinery/atmospherics/components/binary/pump as anything in engine.get_loop_pumps())
		if(engine.has_canister(pump.parents[1]))
			canister_pumps += pump
		else
			atmos_pumps += pump
	if(!length(canister_pumps))
		return pump_step("Injection pumps", atmos_pumps, "no pump found between the coolant source and the vents. Use pipe_network on a coolant vent to see the loop.")
	return pump_step("Injection pumps", canister_pumps, "", atmos_pumps, TRUE)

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
