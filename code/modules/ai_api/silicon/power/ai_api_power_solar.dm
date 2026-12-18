/// Reads a solar control console the way its screen shows it, and says what is wrong when it sees no panels.
/datum/ai_api_tool/awareness/power/solar_status
	name = "solar_status"
	description = "Read a solar control console you can see: its output and capacity, how many panels and which tracker are linked, the tracking mode and the panel angle. If nothing is linked it says why (panels or tracker on another net, or not yet found: use interface_action refresh) and whether the console's net reaches the main grid. name is optional: without it the nearest console in view is read. Read-only; change settings with interface_action."

/datum/ai_api_tool/awareness/power/solar_status/build_input_schema()
	return make_schema(list("name" = text_property("Name of a solar control console as search_view shows it. Leave out to read the nearest one in view.", AI_API_AWARE_MAX_QUERY_LENGTH)))

/datum/ai_api_tool/awareness/power/solar_status/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/problem = get_problem(viewer)
	if(problem)
		return error(problem)
	var/query = get_text_arg(input, "name", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(isnull(query) && !isnull(input?["name"]))
		return error("[describe_text_arg_problem(input, "name", AI_API_AWARE_MAX_QUERY_LENGTH)] Give a console name from search_view, or leave name out.")
	var/list/seen = see_power_things(viewer, AI_API_POWER_MAX_RANGE)
	var/datum/ai_api_scan/scan = seen[1]
	var/list/consoles = list()
	for(var/obj/machinery/power/solar_control/candidate in seen[2])
		consoles += candidate
	if(!length(consoles))
		return error("No solar control console is in view. [move_hint] to a solar maintenance room, such as Port Bow Solar Maintenance, then call this tool again.")
	var/list/labelled = scan.label(consoles)
	var/label = labelled[1]
	if(query)
		var/list/matches = find_matches(assoc_to_keys(labelled), query)
		if(!length(matches))
			return error("No solar control console called [echo_text(query)] is in view. Consoles in view: [describe_candidates(assoc_to_keys(labelled))].")
		if(length(matches) > 1)
			return error("[echo_text(query)] matches several consoles: [describe_candidates(matches)]. Use a longer or exact name.")
		label = matches[1]
	var/obj/machinery/power/solar_control/console = labelled[label]
	return success(describe_console(brain, scan, console, label))

/// Returns the console's readout as the model should read it, followed by what is wrong with it.
/datum/ai_api_tool/awareness/power/solar_status/proc/describe_console(datum/ai_api_brain/brain, datum/ai_api_scan/scan, obj/machinery/power/solar_control/console, label)
	var/list/data = console.ui_data()
	var/supply = display_power_persec(round(data["supply"] || 0))
	var/capacity = display_power_persec(round(data["capacity"] || 0))
	var/list/lines = list("[clean_name(label)] at [describe_offset(scan.center, console)], [get_net_label(brain, console.powernet)].")
	lines += "Tracking: [describe_tracking(data["tracking_state"], data["azimuth_rate"])]. Panel angle [round(data["azimuth_current"] || 0)] degrees."
	lines += "Output [supply] of [capacity] capacity. Linked: [data["connected_panels"] || 0] panels, tracker [data["connected_tracker"] ? "yes" : "no"]."
	lines += diagnose(brain, console)
	return lines.Join("\n")

/// Returns the tracking mode in words.
/datum/ai_api_tool/awareness/power/solar_status/proc/describe_tracking(mode, rate)
	switch(mode)
		if(SOLAR_TRACK_OFF)
			return "off, the panels stay at the set angle"
		if(SOLAR_TRACK_TIMED)
			return "timed, turning [rate || 0] degrees per minute"
		if(SOLAR_TRACK_AUTO)
			return "auto, following the tracker"
	return "unknown"

/// Returns lines saying what is wrong with the console's links, power or net, or that it looks fine.
/datum/ai_api_tool/awareness/power/solar_status/proc/diagnose(datum/ai_api_brain/brain, obj/machinery/power/solar_control/console)
	var/list/problems = list()
	if(console.machine_stat & (BROKEN | NOPOWER))
		problems += "The console is broken or has no power from its own area's APC, so it may not respond."
	var/datum/powernet/net = console.powernet
	if(!net)
		problems += "The console is on no power net: no cable with a power node is under it, so it cannot find any panels. Lay cable under it and join it to the array."
		return problems
	problems += diagnose_links(console, net)
	problems += diagnose_panels(console)
	var/datum/ai_api_power_net_report/report = new
	report.analyse(net, get_net_label(brain, net))
	if(!report.is_main_grid())
		problems += "[report.label] does NOT reach the main grid: no SMES, engine or enough APCs are on it, so the power the array makes feeds nothing. Join its cable to the station's cable or an SMES."
	return length(problems) ? problems : list("No problems found.")

/// Returns lines about panels and the tracker that sit on the console's net but are not linked, or are missing from it.
/datum/ai_api_tool/awareness/power/solar_status/proc/diagnose_links(obj/machinery/power/solar_control/console, datum/powernet/net)
	var/list/problems = list()
	var/panels_on_net = 0
	var/unlinked_panels = 0
	var/unlinked_trackers = 0
	for(var/obj/machinery/power/machine as anything in net.nodes)
		if(istype(machine, /obj/machinery/power/solar))
			var/obj/machinery/power/solar/panel = machine
			panels_on_net++
			if(!panel.control)
				unlinked_panels++
		else if(istype(machine, /obj/machinery/power/tracker))
			var/obj/machinery/power/tracker/tracker = machine
			if(!tracker.control)
				unlinked_trackers++
	if(!length(console.connected_panels) && !panels_on_net)
		problems += "No solar panel is on this console's net, so the panels are wired to a different net. Use power_trace on a panel to get its net, then cable_scan between the array and this room to find the loose ends of the break."
	if(unlinked_panels)
		problems += "[unlinked_panels] panels are on this net but not linked to a console: press refresh (interface_action with action \"refresh\")."
	if(!console.connected_tracker)
		problems += unlinked_trackers ? "A tracker is on this net but not linked: press refresh (interface_action with action \"refresh\")." : "No tracker is linked, so auto tracking is unavailable: use timed tracking or set the angle by hand."
	return problems

/// Returns lines about linked panels that are broken, shadowed or give nothing.
/datum/ai_api_tool/awareness/power/solar_status/proc/diagnose_panels(obj/machinery/power/solar_control/console)
	var/list/problems = list()
	var/broken = 0
	var/shadowed = 0
	var/working = 0
	for(var/obj/machinery/power/solar/panel as anything in console.connected_panels)
		if(panel.machine_stat & BROKEN)
			broken++
		else if(panel.obscured)
			shadowed++
		else if(panel.sunfrac > 0)
			working++
	if(broken)
		problems += "[broken] linked panels are broken."
	if(shadowed)
		problems += "[shadowed] linked panels are shadowed from the sun."
	if(length(console.connected_panels) && !working)
		problems += "No linked panel is lit right now: they may face away from the sun. Turn on auto or timed tracking, or set the angle."
	return problems
