/// Steps 5 to 7 of the checklist: the bypass pump, the space cooling loop and the completeness of the loop.

/// Step 5: every bypass (a pump or valve joining the vents' network to the scrubbers' network, or named bypass) is off or closed.
/datum/ai_api_sm_checker/proc/check_bypass()
	var/list/running = list()
	var/list/fixes = list()
	var/list/bypasses = engine.get_bypass_devices()
	for(var/obj/machinery/atmospherics/components/binary/device as anything in bypasses)
		if(!device.on)
			continue
		running += device
		if(istype(device, /obj/machinery/atmospherics/components/binary/valve))
			fixes += istype(device, /obj/machinery/atmospherics/components/binary/valve/digital) ? fix_click(device, "Close [where(device)]") : fix_hands(device, "Close [where(device)]")
		else
			fixes += fix_power(device, "Turn OFF [where(device)]", FALSE)
	if(length(running))
		return new /datum/ai_api_sm_step("Bypass off", AI_API_SM_MISSING, "[list_where(running)] joins the input and output networks and is ON: the coolant skips the chamber.", fixes)
	return new /datum/ai_api_sm_step("Bypass off", AI_API_SM_DONE, "[length(bypasses) ? "[length(bypasses)] bypass pumps or valves joining input and output, all off" : "nothing joins the input network to the output network"].")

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
