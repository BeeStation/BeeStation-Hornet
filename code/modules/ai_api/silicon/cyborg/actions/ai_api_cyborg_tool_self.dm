/// Uses the active item in hand, like the Z key.
/datum/ai_api_tool/borg_action/use_tool_self
	name = "cyborg_use_tool_self"
	description = "Use your active item on its own, like pressing Z: toggle a baton, deploy or activate it. Works at once."

/datum/ai_api_tool/borg_action/use_tool_self/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/obj/item/active_item = borg.get_active_held_item()
	if(!active_item)
		return error("You have no active item. Equip one with cyborg_select_tool first, using a name from cyborg_status.")
	borg.mode() // The proc the Z key calls.
	return success("Used [strip_html_simple(active_item.name, AI_API_BORG_MAX_QUERY_LENGTH)].")

/// Switches the headlamp.
/datum/ai_api_tool/borg_action/toggle_headlamp
	name = "cyborg_toggle_headlamp"
	description = "Switch your headlamp on or off. Works at once."

/datum/ai_api_tool/borg_action/toggle_headlamp/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	borg.toggle_headlamp()
	return success("Your headlamp is now [borg.lamp_enabled ? "on" : "off"].")

/// Walks into the nearest recharging station.
/datum/ai_api_tool/borg_action/recharge
	name = "cyborg_recharge"
	description = "Walk into the nearest free recharging station. Leave with cyborg_leave_station. Returns at once; fails with an empty battery."

/datum/ai_api_tool/borg_action/recharge/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	if(istype(borg.loc, /obj/machinery/recharge_station))
		return success("You are already in a recharging station.")
	var/obj/machinery/recharge_station/station = find_station(borg)
	if(!station)
		return error("There is no free, working, open recharging station on your level. Wait and try again, ask your AI on binary for help, or find one with cyborg_search \"recharging station\".")
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_RECHARGE, station, "Going to recharge", "You are inside the recharging station and charging.", AI_API_BORG_RECHARGE_TIMEOUT))
		return error("You cannot go to the recharging station now: it vanished or no task could be started. Try cyborg_recharge again.")
	return success("Going to the recharging station at [describe_location(station)], [get_dist(borg, station)] tiles away.")

/// Returns the nearest working, open, empty recharging station on the cyborg's level, or null.
/datum/ai_api_tool/borg_action/recharge/proc/find_station(mob/living/silicon/robot/borg)
	var/obj/machinery/recharge_station/nearest
	for(var/obj/machinery/recharge_station/station as anything in SSmachines.get_machines_by_type(/obj/machinery/recharge_station))
		if(station.z != borg.z || !station.is_operational || !station.state_open || station.occupant)
			continue
		if(!nearest || get_dist(borg, station) < get_dist(borg, nearest))
			nearest = station
	return nearest

/// Steps out of a recharging station.
/datum/ai_api_tool/borg_action/leave_station
	name = "cyborg_leave_station"
	description = "Leave the recharging station you are in. Other containers or machines: cyborg_resist."

/datum/ai_api_tool/borg_action/leave_station/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/obj/machinery/recharge_station/station = borg.loc
	if(!istype(station))
		return success("You are not in a recharging station. If you are inside something else, use cyborg_resist.")
	station.open_machine()
	return success("You stepped out of the recharging station.")
