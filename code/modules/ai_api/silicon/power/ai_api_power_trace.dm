/// Reports the power net of a machine or a cable the viewer can see.
/datum/ai_api_tool/awareness/power/trace
	name = "power_trace"
	description = "Trace the power net of a visible power machine, or of the cable on a tile by direction: supply, load, producers, consumers, whether it reaches the main grid. Read-only."

/datum/ai_api_tool/awareness/power/trace/build_input_schema()
	return make_schema(list("target" = text_property("Power machine name (exact or unique start), or a direction or here for a cable.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("target"))

/datum/ai_api_tool/awareness/power/trace/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/problem = get_problem(viewer)
	if(problem)
		return error(problem)
	var/query = get_text_arg(input, "target", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "target", AI_API_AWARE_MAX_QUERY_LENGTH)] Set target to a power machine's name from search_view, or to north, south, east, west or here for a cable.")
	var/list/seen = see_power_things(viewer, AI_API_POWER_MAX_RANGE)
	var/datum/ai_api_scan/scan = seen[1]
	var/list/things = seen[2]
	var/direction = parse_direction(query)
	if(!isnull(direction))
		return trace_cable(brain, scan, things, direction)
	return trace_machine(brain, scan, things, query)

/// Traces the cables on the tile in a direction from the viewer, or on the viewer's own tile for NONE.
/datum/ai_api_tool/awareness/power/trace/proc/trace_cable(datum/ai_api_brain/brain, datum/ai_api_scan/scan, list/things, direction)
	var/turf/place = direction ? get_step(scan.center, direction) : scan.center
	var/list/cables_here = list()
	for(var/obj/structure/cable/cable in things)
		if(get_turf(cable) == place)
			cables_here += cable
	if(!length(cables_here))
		return error("No cable you can see is [direction ? "on the tile to the [dir2text(direction)]" : "on your own tile"]. Cables under floor tiles are hidden. Call cable_scan to list the cables you can see, or give the name of a power machine from search_view.")
	var/list/lines = list()
	var/list/nets = list()
	for(var/obj/structure/cable/cable as anything in cables_here)
		lines += "Cable ([describe_cable_colour(cable)]) linked [describe_links(cable)], [get_net_label(brain, cable.powernet)]."
		if(cable.powernet)
			nets |= cable.powernet
	for(var/i in 1 to min(length(nets), AI_API_POWER_MAX_TRACED_NETS))
		lines += trace_net(brain, nets[i], null)
	return success(lines.Join("\n"))

/// Traces the visible power machine the query names, by name or #handle.
/datum/ai_api_tool/awareness/power/trace/proc/trace_machine(datum/ai_api_brain/brain, datum/ai_api_scan/scan, list/things, query)
	var/list/labelled = scan.label(filter_machines(things))
	var/handled = lookup_handle(brain.pawn, query)
	if(!isnull(handled))
		var/found = find_handled(handled, labelled, "power machine")
		return istext(found) ? error(found) : describe_machine(brain, scan, found, find_label(labelled, found))
	var/list/matches = find_matches(assoc_to_keys(labelled), query)
	if(!length(matches))
		return error("No power machine called [echo_text(query)] is in view. [length(labelled) ? "Power machines in view: [describe_candidates(assoc_to_keys(labelled))]." : "No power machines are in view. [move_hint] to a place that has some."] Direction words (north, south, east, west, here) trace a cable instead.")
	if(length(matches) > 1)
		return error("[echo_text(query)] matches several power machines: [describe_candidates(matches)]. Use a longer or exact name.")
	return describe_machine(brain, scan, labelled[matches[1]], matches[1])

/// Returns the label the machine has in the labelled list.
/datum/ai_api_tool/awareness/power/trace/proc/find_label(list/labelled, obj/machinery/power/machine)
	for(var/label in labelled)
		if(labelled[label] == machine)
			return label
	return machine.name

/// Returns the trace of one power machine: what it is, where, what is wrong with it and the net it is on.
/datum/ai_api_tool/awareness/power/trace/proc/describe_machine(datum/ai_api_brain/brain, datum/ai_api_scan/scan, obj/machinery/power/machine, label)
	var/list/lines = list("[clean_name(label)], [get_kind_text(machine)] at [describe_offset(scan.center, machine)].")
	lines += get_machine_notes(machine)
	if(istype(machine, /obj/machinery/power/smes))
		var/obj/machinery/power/smes/smes = machine
		lines += trace_net(brain, smes.powernet, "Output side")
		lines += trace_net(brain, smes.terminal?.powernet, "Input side")
	else
		lines += trace_net(brain, get_machine_net(machine), null)
	return success(lines.Join("\n"))

/// Returns the report of a net, or a line saying the machine is on none. side names the side of an SMES, or is null.
/datum/ai_api_tool/awareness/power/trace/proc/trace_net(datum/ai_api_brain/brain, datum/powernet/net, side)
	var/prefix = side ? "[side]: " : ""
	if(!net)
		return "[prefix]not on any power net. A machine joins a net only through a cable on its own tile that has a power node: a cable end with one link or none, or a cable fitted with an extra piece of coil. Use cable_scan to look for the cable and for loose ends nearby."
	var/datum/ai_api_power_net_report/report = new
	report.analyse(net, get_net_label(brain, net))
	return "[prefix][report.to_text()]"

/// Returns a word for what kind of machine this is.
/datum/ai_api_tool/awareness/power/trace/proc/get_kind_text(obj/machinery/power/machine)
	if(istype(machine, /obj/machinery/power/apc))
		return "APC"
	if(istype(machine, /obj/machinery/power/smes))
		return "SMES"
	if(istype(machine, /obj/machinery/power/solar_control))
		return "solar control console"
	if(istype(machine, /obj/machinery/power/solar))
		return "solar panel"
	if(istype(machine, /obj/machinery/power/tracker))
		return "solar tracker"
	if(istype(machine, /obj/machinery/power/terminal))
		return "power terminal"
	return "power machine"

/// Returns lines about the machine itself that explain what it does or does not get from the net.
/datum/ai_api_tool/awareness/power/trace/proc/get_machine_notes(obj/machinery/power/machine)
	var/list/notes = list()
	if(machine.machine_stat & BROKEN)
		notes += "It is broken."
	if(!machine.anchored)
		notes += "It is not anchored, so it does not connect to a net. Wrench it down."
	if(istype(machine, /obj/machinery/power/apc))
		notes += get_apc_notes(machine)
	else if(istype(machine, /obj/machinery/power/smes))
		var/obj/machinery/power/smes/smes = machine
		if(!smes.terminal)
			notes += "It has no input terminal, so it cannot charge."
	else if(istype(machine, /obj/machinery/power/solar))
		var/obj/machinery/power/solar/panel = machine
		notes += "[panel.control ? "Linked to [clean_name(panel.control.name)]" : "Not linked to any solar control console"][panel.obscured ? ", shadowed from the sun" : ""]."
	else if(istype(machine, /obj/machinery/power/tracker))
		var/obj/machinery/power/tracker/tracker = machine
		notes += "[tracker.control ? "Linked to [clean_name(tracker.control.name)]" : "Not linked to any solar control console"]."
	else if(istype(machine, /obj/machinery/power/solar_control))
		var/obj/machinery/power/solar_control/console = machine
		notes += "[length(console.connected_panels)] panels linked, tracker [console.connected_tracker ? "linked" : "not linked"]."
	return notes

/// Returns lines about an APC's terminal and cell.
/datum/ai_api_tool/awareness/power/trace/proc/get_apc_notes(obj/machinery/power/apc/apc)
	var/list/notes = list()
	if(!apc.terminal)
		notes += "It has no terminal, so it takes no power from any net."
	notes += apc.cell ? "Cell at [round(apc.cell.percent())]%." : "It has no cell."
	return notes
