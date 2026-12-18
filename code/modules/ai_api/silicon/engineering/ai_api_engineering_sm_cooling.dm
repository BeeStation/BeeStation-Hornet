/// Steps 5 to 7 of the checklist: the bypass pump, the space cooling loop and the completeness of the loop.

/// Step 5: any bypass pump, which short-circuits the coolant from the output back to the input, is off.
/datum/ai_api_sm_checker/proc/check_bypass()
	var/list/running = list()
	var/list/fixes = list()
	var/bypass_count = 0
	for(var/obj/machinery/atmospherics/components/binary/pump as anything in engine.get_binary_pumps())
		if(!findtext(pump.name, "bypass"))
			continue
		bypass_count++
		if(pump.on)
			running += pump
			fixes += fix_power(pump, "Turn off [where(pump)]", FALSE)
	if(length(running))
		return new /datum/ai_api_sm_step("Bypass pump off", AI_API_SM_MISSING, "[list_where(running)] is ON and short-circuits the loop: the coolant skips the cooling.", fixes)
	return new /datum/ai_api_sm_step("Bypass pump off", AI_API_SM_DONE, "[bypass_count ? "[bypass_count] bypass pumps, all off" : "no pump named bypass found"].")

/// Step 7: the pumps and valves of the space cooling loop (the heat-exchange pipes) are on or open.
/datum/ai_api_sm_checker/proc/check_space_cooling()
	if(!engine.radiator_count)
		return new /datum/ai_api_sm_step("Space cooling loop", AI_API_SM_WARNING, "no heat-exchange (radiator) pipes found on the engine's pipes: only the freezers cool the gas.")
	var/list/shut = list()
	var/list/fixes = list()
	var/list/working = list()
	for(var/obj/machinery/atmospherics/components/binary/device as anything in engine.devices)
		if(!engine.touches_radiator(device) || findtext(device.name, "bypass"))
			continue
		if(device.on)
			working += device
		else
			shut += device
			fixes += istype(device, /obj/machinery/atmospherics/components/binary/valve) ? (istype(device, /obj/machinery/atmospherics/components/binary/valve/digital) ? fix_click(device, "Open [where(device)]") : fix_hands(device, "Open [where(device)]")) : fix_power(device, "Turn on [where(device)]")
	var/detail = "[engine.radiator_count] radiator pipes; [length(working)] pumps or valves open, [length(shut)] closed or off[length(shut) ? " ([list_where(shut)])" : ""]."
	return new /datum/ai_api_sm_step("Space cooling loop", length(shut) ? AI_API_SM_MISSING : AI_API_SM_DONE, detail, fixes)

/// Step 8: gas leaving the vents can come back to the scrubbers over open valves, passing a freezer or radiator.
/datum/ai_api_sm_checker/proc/check_loop_complete()
	var/list/fixes = list()
	var/list/shut = list()
	for(var/obj/machinery/atmospherics/components/binary/valve/valve as anything in engine.get_devices(/obj/machinery/atmospherics/components/binary/valve))
		if(!valve.on && !findtext(valve.name, "bypass"))
			shut += valve
	if(!engine.is_loop_complete())
		if(length(shut))
			fixes += "Closed valves that may break the loop: [list_where(shut)]. Open them, then check again."
		fixes += "Use pipe_network on a scrubber or vent to see where the loop is cut."
		return new /datum/ai_api_sm_step("Loop complete", AI_API_SM_MISSING, "gas from the vents cannot reach the scrubbers over open valves.", fixes)
	if(!engine.loop_passes_cooling())
		return new /datum/ai_api_sm_step("Loop complete", AI_API_SM_WARNING, "the loop is closed but passes no freezer or radiator, so the gas is not cooled.", list("Use pipe_network on a freezer to see which pipes it sits on."))
	return new /datum/ai_api_sm_step("Loop complete", AI_API_SM_DONE, "gas flows from the vents through the cooling back to the scrubbers.")
