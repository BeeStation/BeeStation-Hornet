/**
 * What stops cyborg_pipe_device: the cyborg's tools and position, and the game's own rules for unwrenching.
 */

/// Returns why the cyborg cannot take the device out with the action now, or null if it can. contain says gas will be held by holofans.
/proc/ai_api_pipe_device_blocker(mob/living/silicon/robot/borg, obj/machinery/atmospherics/components/device, kind, action, contain)
	if(!borg.Adjacent(device))
		return "You are not next to the [strip_html_simple(device.name, AI_API_AWARE_MAX_QUERY_LENGTH)]. Walk up to it first with cyborg_move_to."
	if(!ai_api_cyborg_find_wrench(borg))
		return "You carry no wrench. Engineering cyborgs have one: check cyborg_status."
	if(action != AI_API_PIPE_DEVICE_ACTION_REMOVE && !ai_api_cyborg_find_rpd(borg))
		return "You carry no Rapid Pipe Dispenser (RPD) to lay the pipe. Remove the device instead, or ask an engineering cyborg to lay it."
	if(!ai_api_pipe_device_is_valve(kind) && device.on)
		return "The [kind] is running, and the game will not unwrench a running device. Turn it off first (interface_set_power, or ask your AI), then try again."
	if(!device.can_unwrench(null))
		return "The [kind] cannot be unwrenched."
	if(ai_api_pipe_device_pressure_delta(device) <= AI_API_PIPE_DEVICE_SAFE_DELTA)
		return null
	var/delta_text = round(ai_api_pipe_device_pressure_delta(device), AI_API_PIPE_DEVICE_PRESSURE_ROUND)
	if(!contain)
		return "A port of the [kind] with no pipe on it holds [delta_text] kPa above the room, more than the 2 atm the game allows for unwrenching: the gas would throw you. Equalise or vent that part of the line first, or put ATMOS holofans around the tile and call again with contain true."
	return ai_api_pipe_device_containment_problem(borg, get_turf(device))
