/// Only the renderer emits HTML. Overrides supply plain text rows or titled groups of rows.
/datum/proc/get_vv_grand_summary(summary_open = FALSE)
	SHOULD_NOT_OVERRIDE(TRUE)
	var/list/rows = get_vv_summary_data()
	if(length(rows))
		return "<details[summary_open ? " open" : ""]><summary>Summary</summary><ul class='data-column'>[vv_render_summary_rows(rows)]</ul></details>"

/// Append a group without flattening it into the parent list.
/proc/vv_summary_group(list/rows, title, list/children)
	if(length(children))
		rows += list(list(title, children))

/proc/vv_render_summary_rows(list/rows)
	var/list/output = list()
	for(var/row in rows)
		var/label = islist(row) ? row[1] : row
		// Names can already contain entities. Decode once, then encode all text, including group titles.
		// Encode equals signs too so pasted attributes can't resemble VV controls in the source.
		var/encoded = replacetext(html_encode(html_decode("[label]")), "=", "&#61;")
		encoded = replacetext(encoded, "\n", "<br>")
		output += "<li>[encoded]"
		if(islist(row))
			output += "<ul>[vv_render_summary_rows(row[2])]</ul>"
		output += "</li>"
	return output.Join()

/// Return null for datums without a summary, including components with nothing to report.
/datum/proc/get_vv_summary_data()
	return null

/datum/status_effect/get_vv_summary_data()
	var/title = alert_type ? "[id] ([alert_type::name])" : id
	var/timing = duration == STATUS_EFFECT_PERMANENT ? "Permanent" : "Time left: [DisplayTimeText(duration)]"
	return list("[title] / [timing]")

/datum/status_effect/inebriated/get_vv_summary_data()
	. = ..()
	. += "Drunk value: [drunk_value]"

/datum/status_effect/food/get_vv_summary_data()
	. = ..()
	. += "Strength: [strength]"

/datum/status_effect/stacking/get_vv_summary_data()
	. = ..()
	. += "Stacks: [stacks]"

/datum/status_effect/limited_buff/get_vv_summary_data()
	. = ..()
	. += "Stacks: [stacks]/[max_stacks]"

/datum/status_effect/in_love/get_vv_summary_data()
	. = ..()
	. += "Lover: [date]"

/datum/status_effect/offering/get_vv_summary_data()
	. = ..()
	var/taker_count = length(possible_takers)
	. += "Offering [offered_item] to [taker_count ? possible_takers[1] : "nobody"][taker_count > 1 ? " ([taker_count] people)" : ""]"

/datum/controller/subsystem/get_vv_summary_data()
	var/list/flags = get_matching_bitflags("ss_flags", ss_flags)
	. = list("[name] ([type])")
	vv_summary_group(., "Dependencies", dependencies)
	vv_summary_group(., "Dependents", dependents)
	. += list(
		"Wait: [wait]",
		"Init order: [init_order]",
		"Priority: [priority]",
		"Can fire: [can_fire]",
		"Flags: [flags?.Join(" | ") || ss_flags]",
		"State: [state]",
	)
	vv_summary_group(., "Queue", list(
		"Before: [queue_prev ? "[queue_prev.name] ([queue_prev.type])" : "null"]",
		"This: [name] ([type])",
		"Next: [queue_next ? "[queue_next.name] ([queue_next.type])" : "null"]",
	))

/atom/get_vv_summary_data()
	. = list("Integrity: [atom_integrity]/[max_integrity]")
	vv_summary_group(., "Internal reagents", reagents?.get_vv_summary_data())
	if(!isnull(fingerprintslast))
		. += "Last fingerprint: [fingerprintslast]"
	var/list/prints = list()
	for(var/print_key, print_value in forensics?.hiddenprints)
		prints += "[print_key]\n[print_value]"
	vv_summary_group(., "Hidden prints", prints)

/mob/get_vv_summary_data()
	. = ..()
	var/turf/location = get_turf(src)
	var/area/current_area = get_area(location)
	. += list(
		"Name: [name]",
		"Mind: [mind?.name || "(no mind)"]",
		"Location: [location ? "[location.x], [location.y], [location.z] ([current_area?.name])" : "nullspace"]",
		"Client: [client?.key || "(no client)"]",
	)

/mob/living/get_vv_summary_data()
	. = ..()
	if(timeofdeath)
		. += "Time of death: [gameTimestamp(wtime = timeofdeath)] ([DisplayTimeText(world.time - timeofdeath)] ago)"
	var/list/effects = list()
	for(var/datum/status_effect/effect in status_effects)
		effects += effect.get_vv_summary_data()
	vv_summary_group(., "Status effects", effects)
	var/list/components = list()
	for(var/datum/component/component in GetComponents(/datum/component))
		var/list/rows = component.get_vv_summary_data()
		if(length(rows))
			components += rows
	vv_summary_group(., "Components", components)

/datum/component/irradiated/get_vv_summary_data()
	return list("Irradiated / Intensity: [intensity] / Trying to burn: [trying_to_burn ? "TRUE" : "FALSE"]")

/mob/living/carbon/get_vv_summary_data()
	. = ..()
	. += "Damage: BRUTE [getBruteLoss()] | BURN [getFireLoss()] | TOX [getToxLoss()] | OXY [getOxyLoss()] | CLONE [getCloneLoss()] | STAM [stamina?.loss || 0]"
	vv_summary_group(., "DNA", dna?.get_vv_summary_data())
	var/list/organs = list()
	for(var/obj/item/organ/organ in internal_organs)
		organs += "[organ.name] [organ.damage]/[organ.maxHealth][organ.organ_flags & ORGAN_FAILING ? " (FAILED)" : ""]"
	vv_summary_group(., "Organs", organs)

/datum/dna/get_vv_summary_data()
	var/list/active_mutations = list()
	for(var/datum/mutation/mutation in mutations)
		active_mutations += mutation.name
	return list(
		"Species: [species?.name || "(unknown)"] | Blood type: [blood_type]",
		"Active mutations (stability: [stability]): [active_mutations.Join(" | ") || "(none)"]",
	)

/mob/living/simple_animal/revenant/get_vv_summary_data()
	. = ..()
	. += list(
		"Essence: [essence] (+[essence_regen_amount] per tick, max: [essence_regen_cap])",
		"Stolen essence: [essence_accumulated]",
		"Unused stolen essence: [essence_excess]",
		"Stolen perfect souls: [perfectsouls]",
	)

/mob/living/simple_animal/bot/medbot/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Reagent glass", reagent_glass?.get_vv_summary_data())

/datum/gas_mixture/get_vv_summary_data()
	var/total = total_moles()
	. = list("Total moles: [total]")
	var/list/gas_names = GAS_META[META_GAS_NAME]
	for(var/gas_path, amount in moles)
		var/concentration = total > 0 ? round(100 * amount / total, 0.01) : 0
		. += "[gas_names[gas_path]]: [round(amount, 0.01)] mol ([concentration]%)"
	. += list(
		"Temperature: [round(temperature - T0C, 0.01)] C ([round(temperature, 0.01)] K)",
		"Volume: [return_volume()] L",
		"Pressure: [return_pressure()] kPa",
	)
	var/list/reactions = list()
	for(var/datum/gas_reaction/reaction as anything in reaction_results)
		reactions += "[initial(reaction.name)]: [reaction_results[reaction]]"
	vv_summary_group(., "Reaction results", reactions)

/turf/open/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Turf atmosphere", air?.get_vv_summary_data())

/obj/machinery/portable_atmospherics/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Internal atmosphere", air_contents?.get_vv_summary_data())
	vv_summary_group(., "Holding tank", holding?.air_contents?.get_vv_summary_data())

/obj/machinery/atmospherics/components/get_vv_summary_data()
	. = ..()
	var/index = 0
	for(var/datum/gas_mixture/mixture as anything in airs)
		index++
		vv_summary_group(., "Gas group [index]", mixture?.get_vv_summary_data())

/obj/item/tank/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Internal atmosphere", air_contents?.get_vv_summary_data())

/obj/item/latexballon/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Internal atmosphere", air_contents?.get_vv_summary_data())

/obj/structure/transit_tube_pod/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Internal atmosphere", air_contents?.get_vv_summary_data())

/obj/machinery/disposal/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Internal atmosphere", air_contents?.get_vv_summary_data())

/obj/machinery/atmospherics/components/tank/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Internal atmosphere", air_contents?.get_vv_summary_data())

/datum/reagents/get_vv_summary_data()
	var/list/chemicals = list()
	for(var/datum/reagent/chemical in reagent_list)
		chemicals += "[chemical.name] ([chemical.volume]u)"
	return list(
		"Volume: [total_volume]u / [maximum_volume]u",
		"Temperature: [chem_temp] K",
		"Chemicals: [chemicals.Join(" / ") || "(none)"]",
	)

/obj/item/grenade/chem_grenade/get_vv_summary_data()
	. = ..()
	var/index = 0
	for(var/obj/item/reagent_containers/beaker in beakers)
		index++
		vv_summary_group(., "#[index]. [beaker.name]", beaker.reagents?.get_vv_summary_data())

/obj/machinery/get_vv_summary_data()
	. = ..()
	var/list/parts = list()
	for(var/part in component_parts)
		if(istype(part, /datum/stock_part))
			var/datum/stock_part/datum_part = part
			parts += datum_part.name()
		else if(isitem(part))
			var/obj/item/item_part = part
			parts += item_part.name
	if(length(parts))
		. += "Parts: [parts.Join(" | ")]"

/obj/machinery/iv_drip/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data())

/obj/machinery/cryo_cell/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data())

/obj/machinery/biogenerator/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data())

/obj/machinery/reagentgrinder/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data())

/obj/machinery/computer/pandemic/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data())

/obj/machinery/chem_master/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data())

/obj/machinery/chem_heater/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data())

/obj/machinery/chem_dispenser/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data())

/obj/machinery/sleeper/get_vv_summary_data()
	. = ..()
	for(var/obj/item/reagent_containers/vial in inserted_vials)
		vv_summary_group(., vial.name, vial.reagents?.get_vv_summary_data())

/obj/machinery/power/smes/get_vv_summary_data()
	. = ..()
	. += list(
		"Power: [display_power(charge)] ([charge]) / [display_power(capacity)] ([capacity])",
		"Input ([inputting ? "ON" : "OFF"]): [input_level] / [input_level_max]",
		"Output ([outputting ? "ON" : "OFF"]): [output_level] / [output_level_max]",
	)

/obj/machinery/power/apc/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Cell", cell?.get_vv_summary_data())

/datum/stock_part/get_vv_summary_data()
	return list("[name()] (Tier: [tier])")

/obj/item/stock_parts/get_vv_summary_data()
	. = ..()
	. += "Rating: [rating]"

/obj/item/stock_parts/cell/get_vv_summary_data()
	. = ..()
	. += "Power: [display_power(charge)] ([charge]) / [display_power(maxcharge)] ([maxcharge]) ([round(percent())]%)"

/obj/item/encryptionkey/get_vv_summary_data()
	. = ..()
	. += "[name] / Channels: [channels?.Join(" | ") || "(none)"]"

/obj/item/radio/get_vv_summary_data()
	. = ..()
	. += "Frequency: [frequency] / Channels: [channels?.Join(" | ") || "(none)"]"
	vv_summary_group(., "Keyslot 1", istype(keyslot) ? keyslot.get_vv_summary_data() : null)

/obj/item/radio/headset/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Keyslot 2", istype(keyslot2) ? keyslot2.get_vv_summary_data() : null)
