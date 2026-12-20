/// Only the renderer emits HTML. Rows can include a datum for a renderer-defined editor.
/datum/proc/get_vv_grand_summary(summary_open = FALSE, client/viewer)
	SHOULD_NOT_OVERRIDE(TRUE)
	var/list/rows = get_vv_summary_data()
	var/atom_info = isatom(src) && !isarea(src) ? vv_render_atom_summary(src, viewer) : ""
	var/interactive = viewer?.holder && viewer == usr?.client
	if(length(rows) || atom_info || interactive)
		var/quick = interactive ? vv_summary_quick(src, check_rights_for(viewer, R_ADMIN | R_VAREDIT)) : ""
		var/datum/editor_owner = interactive && check_rights_for(viewer, R_VAREDIT) ? src : null
		return "<details[summary_open ? " open" : ""]><summary>Summary</summary><ul class='data-column'>[quick][atom_info][vv_render_summary_rows(rows, editor_owner)][vv_summary_controls(editor_owner, src)]</ul></details>"

/proc/vv_summary_quick(datum/target, can_speak)
	var/list/links = list(VV_HREF_TARGET(target, VV_HK_CALLPROC, "\[Call Proc\]"))
	if(can_speak && ismovable(target))
		links += vv_summary_link(target, target, "say", "Say")
		if(isliving(target))
			links += vv_summary_link(target, target, "emote", "Emote")
	return "<li>Quick: [links.Join(" ")]</li>"

/// Append a group without flattening it into the parent list.
/proc/vv_summary_group(list/rows, title, list/children, datum/editor)
	if(length(children))
		rows += list(list(title, children, editor))

/proc/vv_summary_mixture(list/rows, title, datum/gas_mixture/mixture)
	if(!QDELETED(mixture))
		vv_summary_group(rows, title, mixture.get_vv_summary_data(), mixture)

/proc/vv_summary_text(value)
	var/encoded = replacetext(html_encode(html_decode("[value]")), "=", "&#61;")
	return replacetext(encoded, "\n", "<br>")

/// Build links from the actual subject only. Summary overrides never supply URLs or markup.
/proc/vv_render_location(atom/subject, can_edit, can_jump, can_debug = FALSE)
	var/turf/location = get_turf(subject)
	if(!location)
		return "<li>Location: nullspace</li>"
	var/area/current_area = get_area(location)
	var/area_link = "(FW: [vv_summary_text(current_area?.name)])"
	if(can_jump || can_debug)
		area_link = VV_HREF_TARGET(location, VV_HK_SUMMARY_JUMP, area_link)
	else if(can_edit)
		area_link = "<a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(location)]'>[area_link]</a>"
	if(!(can_edit || can_debug) || !ismovable(subject))
		return "<li>Location: [location.x], [location.y], [location.z]<br>[area_link]</li>"
	var/url = "byond://[VV_HREF_TARGET_INTERNAL(subject, VV_HK_MOVE)]"
	if(!can_edit)
		return "<li>Location: [location.x], [location.y], [location.z]<br>[area_link] <a href='[url];get=1'>\[Get\]</a></li>"
	var/list/coordinates = list()
	for(var/axis in list("x", "y", "z"))
		var/link = "[url];axis=[axis]"
		coordinates += "<a href='[link];delta=-1'>\[-\]</a> <b><a href='[link]'>[location.vars[axis]]</a></b> <a href='[link];delta=1'>\[+\]</a>"
	var/arrows = "<a href='[url];axis=x;delta=-1'>\[◀\]</a> <a href='[url];axis=y;delta=1'>\[▲\]</a> <a href='[url];axis=y;delta=-1'>\[▼\]</a> <a href='[url];axis=x;delta=1'>\[▶\]</a>"
	return "<li>Location: [coordinates.Join(", ")]<br>[arrows] [area_link] <a href='[url];get=1'>\[Get\]</a></li>"

/proc/vv_summary_view_link(datum/target)
	return " <a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(target)]'>\[VV\]</a>"

/proc/vv_render_atom_summary(atom/target, client/viewer)
	var/interactive = viewer?.holder && viewer == usr?.client
	var/can_edit = interactive && check_rights_for(viewer, R_VAREDIT)
	var/where = vv_render_location(target, can_edit, interactive && check_rights_for(viewer, R_ADMIN), interactive && check_rights_for(viewer, R_DEBUG))
	if(!ismob(target))
		return where
	var/mob/subject = target
	var/mind_text = vv_summary_text(subject.mind?.name || "(no mind)")
	if(interactive && subject.mind)
		mind_text += vv_summary_view_link(subject.mind)
	var/client_text = vv_summary_text(subject.client?.key || "(no client)")
	if(interactive && subject.client)
		client_text += vv_summary_view_link(subject.client)
		if(check_rights_for(viewer, R_ADMIN))
			client_text += vv_player_panel_link(subject)
	. = "<li>Name: [vv_summary_text(subject.name)]</li><li>Mind: [mind_text]</li>[where]<li>Client: [client_text]</li>"
	if(!isliving(subject))
		return
	var/mob/living/living = subject
	var/static/list/labels = list("brute" = "BRUTE", "fire" = "BURN", "toxin" = "TOX", "oxygen" = "OXY", "clone" = "CLONE", "brain" = "BRAIN", "stamina" = "STAM")
	var/list/damage = list(
		"brute" = living.getBruteLoss(),
		"fire" = living.getFireLoss(),
		"toxin" = living.getToxLoss(),
		"oxygen" = living.getOxyLoss(),
		"clone" = living.getCloneLoss(),
		"brain" = living.getOrganLoss(ORGAN_SLOT_BRAIN),
		"stamina" = living.stamina?.loss || 0,
	)
	var/list/parts = list()
	for(var/kind in damage)
		var/amount = vv_summary_text(damage[kind])
		var/label = "[labels[kind]] [amount]"
		if(can_edit && (kind != "stamina" || living.stamina))
			label = "<a href='byond://?_src_=vars;[HrefToken()];mobToDamage=[REF(living)];adjustDamage=[kind]'>[labels[kind]] <span id='summary-[kind]'>[amount]</span></a>"
		parts += label
	. += "<li>Damage: [parts.Join(" | ")]</li>"

/// Called through view_var_Topic after CheckAdminHref. Recheck after either modal.
/atom/movable/proc/vv_move_location(list/href_list)
	var/is_get = href_list["get"] == "1"
	var/required_rights = is_get ? (R_VAREDIT | R_DEBUG) : R_VAREDIT
	if(!check_rights(required_rights) || QDELETED(src))
		return
	var/turf/origin = get_turf(src)
	var/turf/destination
	if(is_get)
		destination = get_turf(usr)
	else
		var/axis = href_list["axis"]
		var/list/bounds = list("x" = world.maxx, "y" = world.maxy, "z" = world.maxz)
		if(!origin || !(axis in bounds))
			return
		var/value = origin.vars[axis]
		switch(href_list["delta"])
			if("-1", "1")
				value += text2num(href_list["delta"])
			if(null)
				value = input(usr, "New [axis] coordinate", "Edit location", value) as null|num
				if(!IS_FINITE(value))
					return
			else
				return
		if(QDELETED(src) || !origin || get_turf(src) != origin)
			return
		var/list/coords = list("x" = origin.x, "y" = origin.y, "z" = origin.z)
		coords[axis] = clamp(round(value), 1, bounds[axis])
		if(coords[axis] == origin.vars[axis])
			return
		if(axis == "z" && href_list["delta"])
			if(tgui_alert(usr, "Change Z-level from [origin.z] to [coords[axis]]? (Target: [src])", "Confirm Z-Level Change", list("Yes", "Cancel")) != "Yes")
				return
		destination = locate(coords["x"], coords["y"], coords["z"])
	if(!destination || QDELETED(src) || get_turf(src) != origin || !usr?.client?.holder || !check_rights(required_rights))
		return
	if(forceMove(destination))
		log_admin("[key_name(usr)] moved [src] from [AREACOORD(origin)] to [AREACOORD(destination)] via VV.")
	if(!QDELETED(src))
		usr.client?.vv_show_variables(src)

/proc/vv_render_summary_rows(list/rows, datum/editor_owner)
	var/list/output = list()
	for(var/row in rows)
		if(istype(row, /obj/item/organ))
			var/obj/item/organ/organ = row
			var/damage = vv_summary_text("[organ.damage]/[organ.maxHealth]")
			if(editor_owner && !QDELETED(organ))
				damage = vv_summary_link(editor_owner, organ, "damage", damage)
			output += "<li>[vv_summary_text(organ.name)] [damage][organ.organ_flags & ORGAN_FAILING ? " (FAILED)" : ""]</li>"
			continue
		var/label = islist(row) ? row[1] : row
		output += "<li>[vv_summary_text(label)]"
		if(islist(row) && length(row) == 4 && istype(row[3], /datum/gas_mixture))
			if(editor_owner && vv_summary_actions(row[3]))
				output += " [vv_summary_link(editor_owner, row[3], "adjust", "±", row[4])] [vv_summary_link(editor_owner, row[3], "remove_gas", "×", row[4])]"
		else if(islist(row))
			output += "<ul>[vv_render_summary_rows(row[2], editor_owner)][vv_summary_controls(editor_owner, row[3])]</ul>"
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
	. = list()
	if(!isnull(atom_integrity))
		. += "Integrity: [atom_integrity]/[max_integrity]"
	vv_summary_group(., "Internal reagents", reagents?.get_vv_summary_data(), reagents)
	if(!isnull(fingerprintslast))
		. += "Last fingerprint: [fingerprintslast]"
	var/list/prints = list()
	for(var/print_key, print_value in forensics?.hiddenprints)
		prints += "[print_key]\n[print_value]"
	vv_summary_group(., "Hidden prints", prints)

/proc/vv_access_names(list/codes)
	var/list/names = list()
	for(var/code in codes)
		if(isnum(code))
			names += "[get_access_desc(code)] ([code])"
	return names.Join(", ")

/obj/get_vv_summary_data()
	. = ..()
	// Match gen_access() without initializing or changing the object's access lists.
	var/list/required = req_access || text2access(req_access_txt)
	var/list/one_of = req_one_access || text2access(req_one_access_txt)
	if(length(required))
		. += "Access (all): [vv_access_names(required)]"
	if(length(one_of))
		. += "Access (any): [vv_access_names(one_of)]"

/mob/living/silicon/robot/get_vv_summary_data()
	. = ..()
	if(length(req_access))
		. += "Access (all): [vv_access_names(req_access)]"

/obj/item/card/id/get_vv_summary_data()
	. = ..()
	. += "Registered to: [registered_name || "(unregistered)"] | Assignment: [assignment || "(none)"]"
	var/list/granted = GetAccess()
	if(length(granted))
		. += "Granted access: [vv_access_names(granted)]"

/obj/machinery/door/airlock/get_vv_summary_data()
	. = ..()
	. += "[density ? "Closed" : "Open"] | Bolted: [locked ? "yes" : "no"] | Welded: [welded ? "yes" : "no"]"
	. += "Panel: [panel_open ? "open" : "closed"] | Cut wires: [wires?.cut_wires?.Join(", ") || "none"]"

/obj/item/xenoartifact/get_vv_summary_data()
	. = ..()
	var/datum/component/xenoartifact/artifact = GetComponent(/datum/component/xenoartifact)
	if(!artifact)
		. += "Artifact: no trait component"
		return
	var/list/details = list(
		"Activation: [(artifact.use_cooldown_timer || artifact.cooldown_override) ? "on cooldown" : "ready"] | Targets: [length(artifact.targets)]",
		"Strength: [artifact.trait_strength] | Instability: [artifact.instability]",
		"Calibrated: [artifact.calibrated ? "yes" : "no"] | Calcified: [artifact.calcified ? "yes" : "no"]",
	)
	var/points = 0
	for(var/category in artifact.traits_catagories)
		var/list/traits = list()
		for(var/datum/xenoartifact_trait/trait in artifact.traits_catagories[category])
			points += trait.discovery_reward
			var/description = trait.label_desc || trait.material_desc || ""
			var/separator = findtext(description, ": ")
			var/title = separator ? copytext(description, 1, separator) : (trait.label_name || trait.type)
			if(separator)
				description = copytext(description, separator + 2)
			traits += "\[[title]\] [description] ([trait.discovery_reward] pts)"
		var/title = category == TRAIT_PRIORITY_ACTIVATOR ? "Triggers" : "[capitalize(category)] traits"
		vv_summary_group(details, title, traits)
	details += "Potential discovery points: [points]"
	vv_summary_group(., "Artifact: [artifact.artifact_material?.name || "unknown"]", details)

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
	vv_summary_group(., "DNA", dna?.get_vv_summary_data())
	var/list/organs = list()
	for(var/obj/item/organ/organ in internal_organs)
		organs += organ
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
		. += list(list("[gas_names[gas_path]]: [round(amount, 0.01)] mol ([concentration]%)", null, src, gas_path))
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
	vv_summary_mixture(., "Turf atmosphere", air)

/obj/machinery/portable_atmospherics/get_vv_summary_data()
	. = ..()
	vv_summary_mixture(., "Internal atmosphere", air_contents)
	vv_summary_mixture(., "Holding tank", holding?.air_contents)

/obj/machinery/atmospherics/components/get_vv_summary_data()
	. = ..()
	if(istype(src, /obj/machinery/atmospherics/components/tank))
		var/obj/machinery/atmospherics/components/tank/tank = src
		vv_summary_mixture(., "Internal atmosphere", tank.air_contents)
	var/index = 0
	for(var/datum/gas_mixture/mixture as anything in airs)
		index++
		vv_summary_mixture(., "Pipe Node [index]", mixture)

/obj/item/tank/get_vv_summary_data()
	. = ..()
	vv_summary_mixture(., "Internal atmosphere", air_contents)

/obj/item/latexballon/get_vv_summary_data()
	. = ..()
	vv_summary_mixture(., "Internal atmosphere", air_contents)

/obj/structure/transit_tube_pod/get_vv_summary_data()
	. = ..()
	vv_summary_mixture(., "Internal atmosphere", air_contents)

/obj/machinery/disposal/get_vv_summary_data()
	. = ..()
	vv_summary_mixture(., "Internal atmosphere", air_contents)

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
	vv_summary_group(., "Cell", cell?.get_vv_summary_data(), cell)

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

/// Action keys and captions are fixed here, never taken from the displayed data.
/proc/vv_summary_actions(datum/target)
	if(QDELETED(target))
		return
	if(istype(target, /datum/reagents))
		var/static/list/chemistry = list("add" = "Add", "remove" = "Remove", "clear" = "Clear", "volume" = "Max Vol", "temperature" = "Temp")
		return chemistry
	if(istype(target, /datum/gas_mixture) && !istype(target, /datum/gas_mixture/immutable))
		var/datum/gas_mixture/gas = target
		if(!islist(gas.moles) || !islist(gas.moles_archive))
			return
		var/static/list/atmos = list("gas" = "Add Gas", "temperature" = "Temp", "clear" = "Clear", "react" = "Wake/React")
		return atmos
	if(istype(target, /obj/item/stock_parts/cell) || istype(target, /obj/machinery/power/smes))
		var/static/list/power = list("charge" = "Set Charge", "full" = "Set Full", "empty" = "Set Empty", "capacity" = "Set Max")
		return power

/proc/vv_summary_link(datum/owner, datum/target, action, caption, gas_path)
	var/gas_param = gas_path ? ";summary_gas=[url_encode("[gas_path]")]" : ""
	return "<a href='byond://?_src_=vars;[HrefToken()];[VV_HK_TARGET]=[REF(owner)];[VV_HK_SUMMARY_EDIT]=[action];summary_ref=[REF(target)][gas_param]'>\[[caption]\]</a>"

/proc/vv_summary_controls(datum/owner, datum/target)
	if(!owner)
		return
	var/list/actions = vv_summary_actions(target)
	if(!length(actions))
		return
	var/list/links = list()
	for(var/action in actions)
		links += vv_summary_link(owner, target, action, actions[action])
	return "<li>[links.Join(" ")]</li>"

/// Resolve against the current summary, so a stale ref cannot edit a detached item.
/datum/proc/vv_summary_target(target_ref)
	if(QDELETED(src) || !istext(target_ref))
		return
	if(target_ref == REF(src))
		return src
	if(iscarbon(src))
		var/mob/living/carbon/carbon = src
		for(var/obj/item/organ/organ in carbon.internal_organs)
			if(target_ref == REF(organ))
				return organ
	for(var/list/group as anything in get_vv_summary_data())
		if(islist(group) && group[3] && target_ref == REF(group[3]))
			return group[3]

/// view_var_Topic checks the client's holder and CheckAdminHref before vv_do_topic.
/datum/proc/vv_edit_summary(action, target_ref, gas_type)
	if(action == "say" || action == "emote")
		if(!check_rights(R_ADMIN | R_VAREDIT) || QDELETED(src) || !ismovable(src) || (action == "emote" && !isliving(src)))
			return
		var/message = tgui_input_text(usr, "What should [src] [action]?", "VV summary", max_length = MAX_MESSAGE_LEN)
		if(!message || QDELETED(src) || !usr?.client?.holder || !check_rights(R_ADMIN | R_VAREDIT))
			return
		log_admin("[key_name(usr)] used VV [action] on [src] ([REF(src)]): [vv_summary_text(message)]")
		if(action == "say")
			var/atom/movable/speaker = src
			speaker.say(html_decode(message), forced = "admin speech")
		else
			var/mob/living/actor = src
			actor.emote("me", EMOTE_AUDIBLE, html_encode(html_decode(message)), intentional = TRUE)
		return
	if(!check_rights(R_VAREDIT))
		return
	var/datum/target = vv_summary_target(target_ref)
	if(QDELETED(target))
		return
	var/change
	if(istype(target, /obj/item/organ) && iscarbon(src) && action == "damage")
		var/obj/item/organ/organ = target
		var/value = vv_summary_number("Organ damage", organ.damage)
		if(isnull(value) || !vv_summary_can_apply(target))
			return
		organ.set_organ_damage(value)
		change = "damage to [value]"
	else
		var/list/actions = vv_summary_actions(target)
		var/gas_row = istype(target, /datum/gas_mixture) && (action == "adjust" || action == "remove_gas")
		if(!actions || (!gas_row && !(action in actions)))
			return
		if(istype(target, /datum/reagents))
			change = vv_edit_reagents(target, action)
		else if(istype(target, /datum/gas_mixture))
			change = vv_edit_gas(target, action, gas_type)
		else
			change = vv_edit_charge(target, action)
	if(change)
		log_admin("[key_name(usr)] edited [target] ([target_ref]) via VV summary of [src]: [change].")
		if(!QDELETED(src) && usr?.client?.holder)
			usr.client.vv_show_variables(src)

/datum/proc/vv_summary_can_apply(datum/target)
	return usr?.client?.holder && check_rights(R_VAREDIT) && !QDELETED(target) && vv_summary_target(REF(target)) == target

/proc/vv_summary_number(prompt, current, minimum = 0)
	var/value = tgui_input_number(usr, prompt, "Edit VV summary", clamp(current, minimum, INFINITY), INFINITY, minimum, round_value = FALSE)
	if(IS_FINITE(value) && value >= minimum)
		return value

/datum/proc/vv_edit_reagents(datum/reagents/chemicals, action)
	switch(action)
		if("add", "remove")
			var/list/options = list()
			if(action == "add")
				for(var/path in GLOB.chemical_reagents_list)
					var/datum/reagent/reagent = GLOB.chemical_reagents_list[path]
					options["[reagent.name] ([path])"] = path
			else
				for(var/datum/reagent/reagent in chemicals.reagent_list)
					options["[reagent.name] ([reagent.type])"] = reagent.type
			var/choice = tgui_input_list(usr, "Choose reagent to [action]", "Edit reagents", options)
			if(!choice || !options[choice] || QDELETED(chemicals))
				return
			var/path = options[choice]
			var/amount = vv_summary_number("Amount in units", action == "add" ? 1 : chemicals.get_reagent_amount(path))
			if(!amount || !vv_summary_can_apply(chemicals))
				return
			if(action == "add")
				amount = min(amount, chemicals.maximum_volume - chemicals.total_volume)
				if(amount <= 0 || !chemicals.add_reagent(path, amount))
					return
			else
				amount = min(amount, chemicals.get_reagent_amount(path))
				if(amount <= 0 || !chemicals.remove_reagent(path, amount))
					return
			return "[action] [amount]u of [path]"
		if("clear")
			if(tgui_alert(usr, "Clear all reagents?", "Edit reagents", list("Clear", "Cancel")) != "Clear" || !vv_summary_can_apply(chemicals))
				return
			chemicals.clear_reagents()
			return "cleared reagents"
		if("volume")
			var/value = vv_summary_number("Maximum volume in units", chemicals.maximum_volume)
			if(isnull(value) || !vv_summary_can_apply(chemicals))
				return
			chemicals.maximum_volume = value
			return "maximum volume to [value]u"
		if("temperature")
			var/value = vv_summary_number("Reagent temperature in K", chemicals.chem_temp, TCMB)
			if(isnull(value) || !vv_summary_can_apply(chemicals))
				return
			chemicals.chem_temp = value
			chemicals.handle_reactions()
			return "reagent temperature to [value] K"

/datum/proc/vv_edit_gas(datum/gas_mixture/gas, action, gas_type)
	var/gas_path
	var/value
	switch(action)
		if("adjust", "remove_gas")
			gas_path = text2path(gas_type)
			var/list/gas_names = GAS_META[META_GAS_NAME]
			if(!gas_path || !(gas_path in gas_names) || !(gas_path in gas.moles))
				return
			if(action == "adjust")
				value = vv_summary_number("Adjust [gas_names[gas_path]] moles (negative to subtract)", 0, -INFINITY)
				if(!value)
					return
		if("gas")
			var/list/options = list()
			for(var/path, name in GAS_META[META_GAS_NAME])
				options["[name] ([path])"] = path
			var/choice = tgui_input_list(usr, "Choose gas", "Add gas", options)
			if(!choice || !options[choice])
				return
			gas_path = options[choice]
			value = vv_summary_number("Moles to add", 1)
			if(!value)
				return
		if("temperature")
			value = vv_summary_number("Gas temperature in K", gas.temperature, TCMB)
			if(isnull(value))
				return
		if("clear")
			if(tgui_alert(usr, "Clear all gases?", "Edit atmosphere", list("Clear", "Cancel")) != "Clear")
				return
		else
			if(action != "react")
				return
	if(!vv_summary_can_apply(gas) || !vv_summary_actions(gas))
		return
	switch(action)
		if("adjust", "remove_gas")
			if(!(gas_path in gas.moles))
				return
			var/updated = action == "remove_gas" ? 0 : gas.moles[gas_path] + value
			if(!IS_FINITE(updated))
				return
			if(updated <= 0)
				gas.moles -= gas_path
				return "removed [gas_path]"
			gas.moles[gas_path] = updated
			return "adjusted [gas_path] by [value] mol to [updated] mol"
		if("gas")
			gas.assert_gas(gas_path)
			gas.moles[gas_path] += value
			. = "added [value] mol of [gas_path]"
		if("temperature")
			gas.set_temperature(value)
			. = "gas temperature to [value] K"
		if("clear")
			gas.moles.Cut()
			. = "cleared gases"
		if("react")
			. = "triggered gas reactions"
			gas.react(src)
			if(QDELETED(src))
				return .
			if(isturf(src))
				var/turf/location = src
				location.air_update_turf()
			else if(istype(src, /obj/machinery/atmospherics/components))
				var/obj/machinery/atmospherics/components/component = src
				component.update_parents()
			else if(istype(src, /obj/machinery/portable_atmospherics/canister))
				var/obj/machinery/portable_atmospherics/canister/canister = src
				canister.excited = TRUE
				SSair.start_processing_machine(canister)
				canister.update_icon()

/datum/proc/vv_edit_charge(atom/device, action)
	var/obj/item/stock_parts/cell/cell = istype(device, /obj/item/stock_parts/cell) ? device : null
	var/obj/machinery/power/smes/smes = cell ? null : device
	var/value
	switch(action)
		if("charge")
			value = vv_summary_number("Charge", cell ? cell.charge : smes.charge)
			if(isnull(value))
				return
		if("capacity")
			value = vv_summary_number("Maximum charge", cell ? cell.maxcharge : smes.capacity)
			if(!value)
				return
		if("empty", "full")
			value = 0
		else
			return
	if(!vv_summary_can_apply(device))
		return
	if(action == "capacity")
		if(cell)
			cell.maxcharge = value
			if(cell.chargerate_divide)
				cell.chargerate = value / cell.chargerate_divide
		else
			smes.capacity = value
		value = cell ? cell.charge : smes.charge
	var/maximum = cell ? cell.maxcharge : smes.capacity
	value = action == "full" ? maximum : clamp(value, 0, maximum)
	if(cell)
		cell.charge = value
	else
		smes.charge = value
	device.update_appearance()
	if(istype(src, /obj/machinery/power/apc))
		var/obj/machinery/power/apc/apc = src
		apc.update_appearance()
	return "[action] (charge [value] / [maximum])"
