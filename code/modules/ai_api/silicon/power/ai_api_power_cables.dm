/// Lists the cables the viewer can see, which net each is on, and where a cable ends with nothing joined to it.
/datum/ai_api_tool/awareness/power/cable_scan
	name = "cable_scan"
	description = "List the power cables you can see: which nets they form, which named machines sit on each net, the loose ends (a cable end with nothing joined to it: a break shows as two loose ends facing each other), and each cable piece with its position, links and net. Cables under floor tiles are hidden, so it works where cable is exposed, such as solar arrays and plating. Net ids (A, B...) stay the same between calls. Read-only."

/datum/ai_api_tool/awareness/power/cable_scan/build_input_schema()
	return make_schema(list("range" = number_property("How many tiles around you to scan. Default [AI_API_POWER_DEFAULT_RANGE].", 1, AI_API_POWER_MAX_RANGE)))

/datum/ai_api_tool/awareness/power/cable_scan/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/problem = get_problem(viewer)
	if(problem)
		return error(problem)
	var/range = AI_API_POWER_DEFAULT_RANGE
	if(!isnull(input?["range"]))
		var/chosen = get_number_arg(input, "range", 1, AI_API_POWER_MAX_RANGE)
		if(isnull(chosen))
			return error(describe_number_arg_problem(input, "range", 1, AI_API_POWER_MAX_RANGE))
		range = round(chosen)
	var/list/seen = see_power_things(viewer, range)
	var/datum/ai_api_scan/scan = seen[1]
	var/list/cables = filter_cables(seen[2])
	var/list/machines = filter_machines(seen[2])
	var/list/lines = list(describe_header(viewer))
	if(!length(cables) && !length(machines))
		lines += "No cables or power machines are visible within [range] tiles. Cables under floor tiles are hidden. [move_hint] to where cables are exposed, or widen range."
		return success(lines.Join("\n"))
	lines += describe_nets(brain, cables, machines)
	lines += describe_loose_ends(viewer, scan, cables)
	lines += describe_cables(brain, scan, cables)
	return success(lines.Join("\n"))

/// Returns one line per net seen, with its supply, load and the named machines on it, and a line for machines on no net.
/datum/ai_api_tool/awareness/power/cable_scan/proc/describe_nets(datum/ai_api_brain/brain, list/cables, list/machines)
	var/list/cable_counts = list()
	var/list/net_of_label = list()
	for(var/obj/structure/cable/cable as anything in cables)
		var/label = get_net_label(brain, cable.powernet)
		cable_counts[label]++
		if(cable.powernet)
			net_of_label[label] = cable.powernet
	var/list/machine_counts = list()
	for(var/obj/machinery/power/machine as anything in machines)
		var/datum/powernet/net = get_machine_net(machine)
		var/label = get_net_label(brain, net)
		if(net)
			net_of_label[label] = net
		if(!machine_counts[label])
			machine_counts[label] = list()
		var/list/names = machine_counts[label]
		names[clean_name(machine.name)]++
	var/list/labels = assoc_to_keys(cable_counts) | assoc_to_keys(machine_counts)
	var/list/lines = list()
	for(var/label in sort_list(labels))
		if(length(lines) >= AI_API_POWER_MAX_NETS)
			lines += "...and more nets. Scan with a smaller range."
			break
		lines += describe_net(label, net_of_label[label], cable_counts[label], machine_counts[label])
	return lines

/// Returns the line about one net, or about the machines on no net.
/datum/ai_api_tool/awareness/power/cable_scan/proc/describe_net(label, datum/powernet/net, cable_count, list/machine_names)
	var/machine_text = length(machine_names) ? "Machines: [describe_counts(machine_names)]." : "No machines in view."
	if(!net)
		return "On no net (no cable with a power node under them): [describe_counts(machine_names)]."
	var/datum/ai_api_power_net_report/report = new
	report.analyse(net, label)
	var/grid_text = report.is_main_grid() ? "reaches the main grid" : "separate from the main grid"
	return "[label]: [cable_count] cables seen, supply [display_power_persec(round(net.viewavail))], load [display_power_persec(round(net.viewload))], [grid_text]. [machine_text]"

/// Returns the counts as text such as "20x solar panel, solar tracker", capped.
/datum/ai_api_tool/awareness/power/cable_scan/proc/describe_counts(list/counts)
	var/list/phrases = list()
	for(var/name in counts)
		if(length(phrases) >= AI_API_POWER_MAX_MACHINE_NAMES)
			break
		phrases += counts[name] > 1 ? "[counts[name]]x [name]" : name
	var/more = length(counts) - length(phrases)
	return "[phrases.Join(", ")][more > 0 ? ", and [more] more kinds" : ""]"

/// Returns the lines about the loose cable ends, or one line saying there are none.
/datum/ai_api_tool/awareness/power/cable_scan/proc/describe_loose_ends(mob/living/silicon/viewer, datum/ai_api_scan/scan, list/cables)
	var/list/lines = list()
	var/found = 0
	for(var/obj/structure/cable/cable as anything in cables)
		if(!is_loose_end(cable))
			continue
		if(found++ < AI_API_POWER_MAX_LOOSE_ENDS)
			lines += describe_loose_end(viewer, scan, cable)
	if(!found)
		return list("Loose ends: none in view.")
	if(found > AI_API_POWER_MAX_LOOSE_ENDS)
		lines += "...and [found - AI_API_POWER_MAX_LOOSE_ENDS] more loose ends."
	lines.Insert(1, "Loose ends ([found]), cable ends with nothing joined to them. A gap between two of them is a break:")
	return lines

/// Returns how many other things a cable joins: the cables on its four sides and above and below.
/datum/ai_api_tool/awareness/power/cable_scan/proc/count_links(obj/structure/cable/cable)
	var/links = 0
	for(var/cardinal in GLOB.cardinals)
		if(cable.linked_dirs & cardinal)
			links++
	if(cable.up)
		links++
	if(cable.down)
		links++
	return links

/// Returns TRUE if the cable joins at most one other cable and has no power machine on its tile to end at.
/datum/ai_api_tool/awareness/power/cable_scan/proc/is_loose_end(obj/structure/cable/cable)
	if(count_links(cable) > 1)
		return FALSE
	if(locate(/obj/machinery/power) in get_turf(cable))
		return FALSE
	return TRUE

/// Returns the line about one loose end: where it is, which way it is open and what is next to it.
/datum/ai_api_tool/awareness/power/cable_scan/proc/describe_loose_end(mob/living/silicon/viewer, datum/ai_api_scan/scan, obj/structure/cable/cable)
	var/open_direction = cable.linked_dirs ? REVERSE_DIR(cable.linked_dirs) : NONE
	var/open_text = "joined to nothing"
	if(open_direction)
		var/turf/missing = get_step(cable, open_direction)
		open_text = "open to the [dir2text(open_direction)], the next piece would go at [describe_offset(scan.center, missing)]"
	var/mismatch = describe_colour_mismatch(viewer, cable)
	return "- at [describe_offset(scan.center, cable)] ([describe_cable_colour(cable)]): [open_text].[mismatch ? " [mismatch]" : ""]"

/// Returns a sentence if a cable of another colour touches this one and so cannot join it, or null.
/datum/ai_api_tool/awareness/power/cable_scan/proc/describe_colour_mismatch(mob/living/silicon/viewer, obj/structure/cable/cable)
	if(cable.omni)
		return null
	for(var/cardinal in GLOB.cardinals)
		if(cable.linked_dirs & cardinal)
			continue
		for(var/obj/structure/cable/near in get_step(cable, cardinal))
			if(near.omni || near.cable_color == cable.cable_color || near.invisibility > viewer.see_invisible)
				continue
			return "A [near.cable_color] cable to the [dir2text(cardinal)] touches it but cannot join it: different colours do not connect."
	return null

/// Returns the lines for each cable piece: its net, position, links and colour, nearest first.
/datum/ai_api_tool/awareness/power/cable_scan/proc/describe_cables(datum/ai_api_brain/brain, datum/ai_api_scan/scan, list/cables)
	if(!length(cables))
		return list("No cables in view.")
	var/list/lines = list("Cables (net, east,north, links, colour), nearest first:")
	for(var/i in 1 to min(length(cables), AI_API_POWER_MAX_CABLE_LINES))
		var/obj/structure/cable/cable = cables[i]
		var/net_id = cable.powernet ? get_net_id(brain, cable.powernet) : "-"
		lines += "[net_id] [describe_offset(scan.center, cable)] [describe_links(cable)] [describe_cable_colour(cable)]"
	if(length(cables) > AI_API_POWER_MAX_CABLE_LINES)
		lines += "...and [length(cables) - AI_API_POWER_MAX_CABLE_LINES] more cables. Scan with a smaller range to see them."
	return lines
