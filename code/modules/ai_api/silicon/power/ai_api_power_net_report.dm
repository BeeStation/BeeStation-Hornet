/**
 * What the model is told about one power net: supply and load, who produces and who consumes, and whether it reaches the station grid.
 *
 * Supply and load are the figures the power monitor shows (they lag the real values by a few seconds).
 * "Main grid" is a judgement from what is on the net: an SMES, an engine or generator, or several APCs.
 */
/datum/ai_api_power_net_report
	/// The net described.
	var/datum/powernet/net
	/// The net's name for the model, such as "net A".
	var/label
	/// Producer description to how many of them are on the net, for generators.
	var/list/generator_counts = list()
	/// Solar panels on the net.
	var/solar_panels = 0
	/// Solar panels on the net that are working and in the sun.
	var/solar_lit = 0
	/// One line per SMES that feeds the net.
	var/list/smes_outputs = list()
	/// Names of the APCs on the net, through their terminals.
	var/list/apc_names = list()
	/// How many SMES units charge from the net through their input terminal.
	var/smes_inputs = 0
	/// Names of the solar control consoles on the net.
	var/list/console_names = list()
	/// Solar trackers on the net.
	var/trackers = 0
	/// Name to count of every other power machine on the net.
	var/list/other_counts = list()
	/// Whether an SMES is on either side of the net.
	var/has_smes = FALSE
	/// Whether a generator or engine machine is on the net.
	var/has_engine = FALSE

/// Fills the report from the machines on the net. Returns the report.
/datum/ai_api_power_net_report/proc/analyse(datum/powernet/powernet, net_label)
	net = powernet
	label = net_label
	for(var/obj/machinery/power/machine as anything in net.nodes)
		add_machine(machine)
	return src

/// Returns a machine name that is safe to put in a result.
/datum/ai_api_power_net_report/proc/clean(name)
	return strip_html_simple("[name]", AI_API_POWER_MAX_NAME_LENGTH)

/// Sorts one machine of the net into what it does for the net.
/datum/ai_api_power_net_report/proc/add_machine(obj/machinery/power/machine)
	if(istype(machine, /obj/machinery/power/terminal))
		add_terminal(machine)
	else if(istype(machine, /obj/machinery/power/smes))
		add_smes(machine)
	else if(istype(machine, /obj/machinery/power/solar))
		add_solar(machine)
	else if(istype(machine, /obj/machinery/power/tracker))
		trackers++
	else if(istype(machine, /obj/machinery/power/solar_control))
		console_names += clean(machine.name)
	else if(is_generator(machine))
		add_generator(machine)
	else
		other_counts[clean(machine.name)]++

/// Returns TRUE if the machine makes power for the net or is the engine itself.
/datum/ai_api_power_net_report/proc/is_generator(obj/machinery/power/machine)
	var/static/list/generator_types = typecacheof(list(/obj/machinery/power/port_gen, /obj/machinery/power/rtg, /obj/machinery/power/turbine, /obj/machinery/power/energy_accumulator, /obj/machinery/power/supermatter_crystal))
	return is_type_in_typecache(machine, generator_types)

/// A terminal is where an APC or an SMES takes power from the net.
/datum/ai_api_power_net_report/proc/add_terminal(obj/machinery/power/terminal/terminal)
	var/obj/machinery/power/master = terminal.master
	if(istype(master, /obj/machinery/power/apc))
		apc_names += clean(master.name)
	else if(istype(master, /obj/machinery/power/smes))
		smes_inputs++
		has_smes = TRUE

/// An SMES on the net feeds it with its stored charge.
/datum/ai_api_power_net_report/proc/add_smes(obj/machinery/power/smes/smes)
	has_smes = TRUE
	var/charge_percent = smes.capacity ? round(AI_API_POWER_PERCENT * smes.charge / smes.capacity) : 0
	var/output_text = smes.outputting ? "outputting [display_power(round(smes.output_used))]" : "not outputting"
	if(smes.machine_stat & BROKEN)
		output_text = "broken"
	smes_outputs += "SMES [clean(smes.name)] ([charge_percent]% charge, [output_text])"

/// A panel makes power while it is whole and in the sun.
/datum/ai_api_power_net_report/proc/add_solar(obj/machinery/power/solar/panel)
	solar_panels++
	if(panel.sunfrac > 0 && !(panel.machine_stat & BROKEN))
		solar_lit++

/// A generator is counted by name, with whether a portable one runs.
/datum/ai_api_power_net_report/proc/add_generator(obj/machinery/power/machine)
	has_engine = TRUE
	var/description = clean(machine.name)
	if(istype(machine, /obj/machinery/power/port_gen))
		var/obj/machinery/power/port_gen/generator = machine
		description = "[description] ([generator.active ? "running" : "off"])"
	generator_counts[description]++

/// Returns whether the net looks like part of the station grid, as text with the reason.
/datum/ai_api_power_net_report/proc/describe_grid()
	if(has_smes)
		return "Main grid: probably yes, an SMES is on it."
	if(has_engine)
		return "Main grid: probably yes, an engine or generator is on it."
	if(length(apc_names) >= AI_API_POWER_GRID_MIN_APCS)
		return "Main grid: probably yes, [length(apc_names)] APCs are on it."
	return "Main grid: NO. It has no SMES, no engine and few APCs, so it is a separate section that feeds nothing else."

/// Returns TRUE if the report says the net is likely the station grid.
/datum/ai_api_power_net_report/proc/is_main_grid()
	return has_smes || has_engine || length(apc_names) >= AI_API_POWER_GRID_MIN_APCS

/// Returns the producers as a list of phrases.
/datum/ai_api_power_net_report/proc/describe_producers()
	var/list/phrases = list()
	if(solar_panels)
		phrases += "[solar_panels]x solar panel ([solar_lit] working in the sun)"
	phrases += smes_outputs
	for(var/description in generator_counts)
		phrases += "[generator_counts[description]]x [description]"
	return phrases

/// Returns the consumers as a list of phrases.
/datum/ai_api_power_net_report/proc/describe_consumers()
	var/list/phrases = list()
	if(length(apc_names))
		var/list/shown = list()
		for(var/i in 1 to min(length(apc_names), AI_API_POWER_MAX_APC_NAMES))
			shown += apc_names[i]
		var/more = length(apc_names) - length(shown)
		phrases += "[length(apc_names)] APCs ([shown.Join(", ")][more > 0 ? ", and [more] more" : ""])"
	if(smes_inputs)
		phrases += "[smes_inputs]x SMES charging from it"
	return phrases

/// Returns the other machines as a phrase, capped, or null if there are none.
/datum/ai_api_power_net_report/proc/describe_others()
	var/list/phrases = list()
	for(var/name in other_counts)
		if(length(phrases) >= AI_API_POWER_MAX_MACHINE_NAMES)
			break
		phrases += "[other_counts[name]]x [name]"
	if(!length(phrases))
		return null
	var/more = length(other_counts) - length(phrases)
	return "Other machines: [phrases.Join(", ")][more > 0 ? ", and [more] more kinds" : ""]."

/// Returns the report as lines of text for the model.
/datum/ai_api_power_net_report/proc/to_text()
	var/supply = round(net.viewavail)
	var/load = round(net.viewload)
	var/list/lines = list("[label]: supply [display_power_persec(supply)], load [display_power_persec(load)], [length(net.cables)] cables, [length(net.nodes)] machines.")
	var/list/producers = describe_producers()
	lines += "Producers: [length(producers) ? producers.Join("; ") : "none, nothing on this net makes power"]."
	var/list/consumers = describe_consumers()
	lines += "Consumers: [length(consumers) ? consumers.Join("; ") : "none"]."
	if(length(console_names) || trackers)
		lines += "Solar equipment: [length(console_names)] control consoles[length(console_names) ? " ([english_list(console_names)])" : ""], [trackers] trackers."
	var/other_text = describe_others()
	if(other_text)
		lines += other_text
	if(load > supply)
		lines += "WARNING: load is above supply, so machines on this net can lose power."
	lines += describe_grid()
	return lines.Join("\n")
