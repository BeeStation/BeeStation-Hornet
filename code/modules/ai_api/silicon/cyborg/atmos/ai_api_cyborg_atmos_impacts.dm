/**
 * What taking out a device does to the gas lines, in words the model can act on.
 *
 * Written from the game's code: unwrenching merges the gas of every connected port of the device back into the pipenet on that port
 * (relocate_airs in components_base.dm), and only the gas of a port with no pipe is dumped on the tile. Open pipe ends do not leak.
 */

/// Returns the text for the join of the pipenets by a pipe in the gap, for the kind of device. replacing says a pipe is laid now.
/proc/ai_api_pipe_device_join_text(obj/machinery/atmospherics/components/device, kind, replacing)
	var/subject = replacing ? "Replacing a [kind] with a pipe" : "A pipe laid in the gap"
	switch(kind)
		if(AI_API_PIPE_DEVICE_KIND_PUMP, AI_API_PIPE_DEVICE_KIND_VOLUME_PUMP, AI_API_PIPE_DEVICE_KIND_GATE)
			return "[subject] joins the two pipenets: they now share their gases. Gas moves between them faster, and anything that cools one now cools the merged pipenet."
		if(AI_API_PIPE_DEVICE_KIND_FILTER)
			return "[subject] means the gas is no longer filtered: the input gas is now spread equally between both outputs."
		if(AI_API_PIPE_DEVICE_KIND_MIXER)
			return "[subject] means the mix ratio is gone: the inputs merge freely."
	if(device.on)
		return "[subject] joins the two pipenets for good. The valve is open now, so flow does not change, but the line can no longer be shut."
	return "[subject] joins the two pipenets for good. The valve is closed now, so this opens the path: they share their gases and the line can no longer be shut."

/// Returns what a straight pipe leaves open on a filter or mixer: its side port and the way it faces. Empty for a two-port device.
/proc/ai_api_pipe_device_dropped_text(obj/machinery/atmospherics/components/device, kind)
	var/dropped = ai_api_pipe_device_dropped_port(device)
	if(!dropped)
		return ""
	var/list/names = ai_api_pipe_device_port_names(kind)
	var/list/port_dirs = ai_api_pipe_device_port_dirs(device)
	return " The pipe joins [names[1]] ([dir2text(port_dirs[1])]) to [names[device.device_type]] ([dir2text(port_dirs[device.device_type])]) in a line; [names[dropped]] ([dir2text(port_dirs[dropped])]) is dropped and left open-ended."

/// Returns what happens to the gas in and around the device when it comes off.
/proc/ai_api_pipe_device_release_text(obj/machinery/atmospherics/components/device, contain)
	var/unconnected = ai_api_pipe_device_unconnected_ports(device)
	var/text = "The gas inside the device goes back into the pipes it was joined to, and open pipe ends keep their gas and do not leak."
	if(unconnected)
		text += " [unconnected] of its ports have no pipe, so that gas is dumped on this tile once."
	var/delta = ai_api_pipe_device_pressure_delta(device)
	if(delta > AI_API_PIPE_DEVICE_SAFE_DELTA)
		var/fling = round(delta / AI_API_PIPE_DEVICE_FLING_KPA_PER_TILE)
		text += " A port with no pipe holds [round(delta, AI_API_PIPE_DEVICE_PRESSURE_ROUND)] kPa above the room: the game throws whoever unwrenches it about [fling] tiles."
		if(contain)
			text += " With the holofans up, the gas dumped on the tile will be held there: [round(delta, AI_API_PIPE_DEVICE_PRESSURE_ROUND)] kPa will leak into the holofan-contained tiles."
	return text

/// Returns "input 120.0 kPa, output 80.0 kPa" for the ports of the device, "no pipe" where a port has none.
/proc/ai_api_pipe_device_pressure_text(obj/machinery/atmospherics/components/device, kind)
	var/list/names = ai_api_pipe_device_port_names(kind)
	var/list/parts = list()
	for(var/port in 1 to device.device_type)
		var/pressure = ai_api_pipe_device_port_pressure(device, port)
		parts += "[names[port]] [isnull(pressure) ? "no pipe" : "[round(pressure, AI_API_PIPE_DEVICE_PRESSURE_ROUND)] kPa"]"
	return parts.Join(", ")

/// Returns the full preview: what is there, the pressures, what each action does and what blocks it now (blocker, or null).
/proc/ai_api_pipe_device_preview_text(obj/machinery/atmospherics/components/device, kind, contain, blocker)
	var/list/lines = list()
	lines += "[strip_html_simple(device.name, AI_API_AWARE_MAX_QUERY_LENGTH)] ([kind]) at ([device.x],[device.y]), layer [device.piping_layer]. Pressure now: [ai_api_pipe_device_pressure_text(device, kind)]."
	lines += "remove: [ai_api_pipe_device_release_text(device, contain)] Its pipes are left open-ended: no flow between them. Lay a pipe in the gap to rejoin them. [ai_api_pipe_device_join_text(device, kind, FALSE)]"
	lines += "replace_with_pipe: [ai_api_pipe_device_join_text(device, kind, TRUE)][ai_api_pipe_device_dropped_text(device, kind)]"
	lines += blocker ? "Blocked now: [blocker]" : "Nothing blocks it now."
	return lines.Join("\n")
