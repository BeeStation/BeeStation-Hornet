/// Default to cancellation, including when using native BYOND alerts.
/proc/vv_confirm(message, title)
	return tgui_alert(usr, message, title, list("CANCEL", "CONFIRM")) == "CONFIRM"

/// Only the renderer emits HTML. Rows can include a datum for a renderer-defined editor.
/datum/proc/get_vv_grand_summary(summary_open = FALSE, client/viewer)
	SHOULD_NOT_OVERRIDE(TRUE)
	var/list/rows = get_vv_summary_data()
	var/atom_info = isatom(src) && !isarea(src) ? vv_render_atom_summary(src, viewer) : ""
	var/interactive = viewer?.holder && viewer == usr?.client
	if(length(rows) || atom_info || interactive)
		var/quick = interactive ? vv_summary_quick(src, viewer.holder.rank.rights) : ""
		var/datum/editor_owner = interactive && check_rights_for(viewer, R_VAREDIT) ? src : null
		return "<details[summary_open ? " open" : ""]><summary>Summary</summary><ul class='data-column'>[quick][atom_info][vv_render_summary_rows(rows, editor_owner)][vv_summary_controls(editor_owner, src)]</ul></details>"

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
		area_link = "<a data-tip='jump' href='byond://[VV_HREF_TARGET_INTERNAL(location, VV_HK_SUMMARY_JUMP)]'>[area_link]</a>"
	else if(can_edit)
		area_link = "<a data-tip='turf' href='byond://?_src_=vars;[HrefToken()];Vars=[REF(location)]'>[area_link]</a>"
	if(!(can_edit || can_debug) || !ismovable(subject))
		return "<li>Location: [location.x], [location.y], [location.z]<br>[area_link]</li>"
	var/url = "byond://[VV_HREF_TARGET_INTERNAL(subject, VV_HK_MOVE)]"
	if(!can_edit)
		return "<li>Location: [location.x], [location.y], [location.z]<br>[area_link] <a class='vv-btn' data-tip='get' href='[url];get=1'>Get</a></li>"
	var/list/coordinates = list()
	for(var/axis in list("x", "y", "z"))
		var/link = "[url];axis=[axis]"
		coordinates += "<a class='vv-btn' data-tip='[axis]-' href='[link];delta=-1'>-</a> <b><a data-tip='[axis]' href='[link]'>[location.vars[axis]]</a></b> <a class='vv-btn' data-tip='[axis]+' href='[link];delta=1'>+</a>"
	var/arrows = "<a class='vv-btn' data-tip='x-' href='[url];axis=x;delta=-1'>◀</a> <a class='vv-btn' data-tip='y+' href='[url];axis=y;delta=1'>▲</a> <a class='vv-btn' data-tip='y-' href='[url];axis=y;delta=-1'>▼</a> <a class='vv-btn' data-tip='x+' href='[url];axis=x;delta=1'>▶</a>"
	return "<li>Location: [coordinates.Join(", ")]<br>[arrows] [area_link] <a class='vv-btn' data-tip='get' href='[url];get=1'>Get</a></li>"

/proc/vv_summary_view_link(datum/target)
	return " <a class='vv-btn' data-tip='vv' href='byond://?_src_=vars;[HrefToken()];Vars=[REF(target)]'>VV</a>"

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
			label = "<a data-tip='hurt' href='byond://?_src_=vars;[HrefToken()];mobToDamage=[REF(living)];adjustDamage=[kind]'>[labels[kind]] <span id='summary-[kind]'>[amount]</span></a>"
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
		if(axis == "z")
			if(!vv_confirm("Change Z-level from [origin.z] to [coords[axis]]? (Target: [src])", "Confirm Z-Level Change"))
				return
		destination = locate(coords["x"], coords["y"], coords["z"])
	if(!destination || QDELETED(src) || get_turf(src) != origin || !usr?.client?.holder || !check_rights(required_rights))
		return
	admin_teleport(destination)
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
		else if(islist(row) && istype(row[3], /datum/wires))
			var/datum/wires/wire_set = row[3]
			if(editor_owner && !QDELETED(wire_set))
				output += " [vv_summary_link(editor_owner, wire_set, "wire_open", "Wires")] [vv_summary_link(editor_owner, wire_set, "wire_repair_all", "Repair All")]"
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
	if(istype(wires) && !QDELETED(wires))
		. += wires.get_vv_summary_data()
	if(!isnull(fingerprintslast))
		. += "Last fingerprint: [fingerprintslast]"
	var/list/prints = list()
	for(var/print_key, print_value in forensics?.hiddenprints)
		prints += "[print_key]\n[print_value]"
	vv_summary_group(., "Hidden prints", prints)

/datum/wires/get_vv_summary_data()
	return list(list("Wires: [length(cut_wires)]/[length(wires)] cut", null, src))

/datum/wires/proc/vv_show_wires(datum/owner)
	if(!usr?.client?.holder || !check_rights(R_VAREDIT) || QDELETED(owner) || QDELETED(src) || QDELETED(holder))
		return
	usr.client << browse(vv_wires_html(owner), "window=vv_wires_[REF(src)];size=740x540")

/// Keep the tester bound to its original owner even if both VV windows are open.
/datum/wires/proc/vv_refresh_wires(datum/owner)
	vv_show_wires(owner)
	var/list/windows = list(owner) | list(holder, src)
	for(var/datum/target as anything in windows)
		if(QDELETED(target) || !usr?.client?.holder || !winexists(usr.client, "variables[REF(target)]"))
			continue
		// winexists sleeps.
		if(!QDELETED(target) && usr?.client?.holder && check_rights(R_VAREDIT))
			usr.client.vv_show_variables(target, show_wire_tester = FALSE)

/datum/wires/proc/vv_wires_html(datum/owner)
	var/list/output = list({"
		<!doctype html><html><head><title>VV Wires</title>
		<link rel="stylesheet" href="[html_encode(SSassets.transport.get_asset_url("view_variables.css"))]">
		<style>
			body { margin: 12px; }
			h2 { font-size: 14px; margin: 0 0 6px; }
			table { border-collapse: collapse; width: 100%; margin: 10px 0; }
			th, td { text-align: left; padding: 4px; border-bottom: 1px solid #ccc; }
			th { background: #eee; }
			td:first-child, td:last-child { white-space: nowrap; }
			i { display: inline-block; width: 10px; height: 10px; border: 1px solid #777; }
			.cut { color: #a12020; font-weight: bold; }
		</style></head><body>
		<h2>[vv_summary_text(holder.name)] &mdash; [vv_summary_text(proper_name)]</h2>
	"})
	for(var/status in get_status())
		output += "<div>[vv_summary_text(status)]</div>"
	output += "<table><tr><th>Color</th><th>Purpose</th><th>Description</th><th>State</th><th>Actions</th></tr>"
	// Only allow color names in the CSS value, even on var-edited wire sets.
	var/static/regex/color_name = regex("^\[a-zA-Z]+$")
	for(var/wire_color, wire_type in colors)
		if(!istext(wire_color) || !istext(wire_type))
			continue
		var/swatch = color_name.Find(wire_color) ? wire_color : "transparent"
		var/purpose = is_dud(wire_type) ? "Dud ([wire_type])" : wire_type
		var/obj/item/assembly/attached = get_attached(wire_color)
		output += "<tr><td><i style='background-color:[html_encode(swatch)]'></i> [vv_summary_text(capitalize(wire_color))]</td><td>[vv_summary_text(purpose)]"
		if(attached)
			output += "<br>Attached: [vv_summary_text(attached.name)]"
		output += "</td><td>[vv_summary_text(vv_wire_description(wire_type))]</td>"
		if(is_cut(wire_type))
			output += "<td class='cut'>cut</td><td>[vv_summary_link(owner, src, "wire_mend", "Mend", wire_color = wire_color)]"
		else
			output += "<td>intact</td><td>[vv_summary_link(owner, src, "wire_cut", "Cut", wire_color = wire_color)] [vv_summary_link(owner, src, "wire_pulse", "Pulse", wire_color = wire_color)]"
		output += "</td></tr>"
	output += "</table>[vv_summary_link(owner, src, "wire_repair_all", "Repair All")] [vv_summary_link(owner, src, "wire_cut_all", "Cut All")] [vv_summary_link(owner, src, "wire_refresh", "Refresh")]"
	output += "<div id='vv-tooltip' class='vv-tooltip'></div><script>[vv_tooltip_script()]</script></body></html>"
	return output.Join()

/// Device-specific effects from on_cut/on_pulse and holder checks of is_cut().
/datum/wires/proc/vv_wire_description(wire_type)
	// Explosives use dud identifiers for live triggers.
	if(is_dud(wire_type))
		if(istype(src, /datum/wires/explosive/pizza))
			return "Cut: detonate unless defused. Pulse: detonate."
		if(istype(src, /datum/wires/explosive/gibtonite))
			return "Cut, mend or pulse: trigger gibtonite reaction."
		if(istype(src, /datum/wires/explosive))
			return "Cut, mend or pulse: prime explosive."
		return "No effect (dud wire)."
	var/static/list/descriptions = list(
		/datum/wires/airalarm = list(
			WIRE_POWER = "Cut: short power, possible shock. Pulse: short for 2 min.",
			WIRE_IDSCAN = "Cut: lock controls. Pulse: toggle lock.",
			WIRE_AI = "Cut: enable AI control. Pulse: disable for 10 s.",
			WIRE_PANIC = "Cut: panic siphon. Pulse: switch between automatic and panic modes if powered.",
			WIRE_ALARM = "Cut or mend: raise atmos alarm. Pulse: clear alarm.",
			WIRE_SPEAKER = "Cut: mute speaker.",
		),
		/datum/wires/airlock = list(
			WIRE_POWER1 = "Cut: lose main power, possible shock. Pulse: interrupt main power.",
			WIRE_POWER2 = "Cut: lose main power, possible shock. Pulse: interrupt main power.",
			WIRE_BACKUP1 = "Cut: lose backup power. Pulse: interrupt backup power.",
			WIRE_BACKUP2 = "Cut: lose backup power. Pulse: interrupt backup power.",
			WIRE_OPEN = "Cut: block normal opening. Pulse: open or close if access permits.",
			WIRE_BOLTS = "Cut: drop bolts. Pulse: toggle bolts.",
			WIRE_IDSCAN = "Cut: bypass ID scan. Pulse: flash denial and cancel emergency access when closed.",
			WIRE_AI = "Cut: disrupt AI control. Pulse: disrupt for 1 s.",
			WIRE_SHOCK = "Cut: electrify until mended. Pulse: electrify briefly. Both can shock you.",
			WIRE_SAFETY = "Cut: disable safeties. Pulse: toggle safeties and close.",
			WIRE_TIMING = "Cut: disable auto-close. Pulse: toggle speed.",
			WIRE_BOLTLIGHT = "Cut: disable bolt lights. Pulse: toggle lights.",
			WIRE_ZAP1 = "Pulse: shock a living user.",
			WIRE_ZAP2 = "Pulse: shock a living user.",
		),
		/datum/wires/apc = list(
			WIRE_POWER1 = "Cut: short power, possible shock. Pulse: short for 2 min.",
			WIRE_POWER2 = "Cut: short power, possible shock. Pulse: short for 2 min.",
			WIRE_IDSCAN = "Pulse: unlock for 30 s.",
			WIRE_AI = "Cut: disable AI control. Pulse: disable for 1 s.",
		),
		/datum/wires/autolathe = list(
			WIRE_HACK = "Cut: enable hacked mode. Pulse: toggle it for 6 s.",
			WIRE_DISABLE = "Cut: disable machine. Pulse: toggle for 6 s.",
			WIRE_SHOCK = "Cut: electrify. Pulse: toggle for 6 s.",
			WIRE_ZAP = "Cut or mend: risk a shock.",
			WIRE_ACTIVATE = "Pulse: start processing.",
		),
		/datum/wires/dna_scanner = list(
			WIRE_IDSCAN = "Cut: ignore ID. Pulse: toggle ID bypass temporarily.",
			WIRE_BOLTS = "Pulse: toggle lock.",
			WIRE_OPEN = "Cut: open and lock if bolts are intact. Pulse: open or close if unlocked.",
			WIRE_LIMIT = "Cut: prevent console use of scanner.",
			WIRE_ZAP1 = "Cut or pulse: risk a shock.",
			WIRE_ZAP2 = "Cut or pulse: risk a shock.",
		),
		/datum/wires/ecto_sniffer = list(
			WIRE_ACTIVATE = "Cut: disable sensor. Pulse: activate sniffer.",
		),
		/datum/wires/emitter = list(
			WIRE_ACTIVATE = "Pulse: fire a beam.",
			WIRE_INTERFACE = "Pulse: switch projectile mode.",
			WIRE_POWER = "Pulse: toggle power if welded and connected.",
		),
		/datum/wires/explosive/pizza = list(
			WIRE_DISARM = "Cut: defuse. Pulse: toggle defusal.",
		),
		/datum/wires/fax = list(
			WIRE_SHOCK = "Cut: electrify until mended. Pulse: electrify briefly.",
			WIRE_SIGNAL = "Cut: hide from network. Pulse: toggle visibility.",
			WIRE_THROW = "Cut: hurl contents. Pulse: toggle hurling.",
			WIRE_LOADCHECK = "Cut: allow exotic faxes. Pulse: toggle permission.",
		),
		/datum/wires/mass_driver = list(
			WIRE_LAUNCH = "Pulse: fire mass driver.",
		),
		/datum/wires/mecha = list(
			WIRE_IDSCAN = "Cut: clear ID lock. Pulse: toggle lock.",
			WIRE_DISARM = "Cut or pulse: disable equipment.",
			WIRE_ZAP = "Cut: short circuit. Pulse: toggle short circuit.",
			WIRE_LIGHT = "Cut: turn on lights. Pulse: toggle lights.",
			WIRE_OVERCLOCK = "Cut: stop overclocking. Pulse: toggle overclocking.",
		),
		/datum/wires/microwave = list(
			WIRE_ACTIVATE = "Cut: disable microwave. Pulse: start cooking.",
		),
		/datum/wires/mod = list(
			WIRE_HACK = "Cut: clear access requirements. Pulse: toggle lock.",
			WIRE_DISABLE = "Cut or pulse: cause a malfunction.",
			WIRE_SHOCK = "Cut: electrify until mended. Pulse: electrify briefly.",
			WIRE_INTERFACE = "Cut: break interface. Pulse: toggle interface fault.",
		),
		/datum/wires/mulebot = list(
			WIRE_POWER1 = "Cut: disconnect power. Pulse: flicker charge light.",
			WIRE_POWER2 = "Cut: disconnect power. Pulse: flicker charge light.",
			WIRE_AVOIDANCE = "Cut: knock people over. Pulse: flash warning lights.",
			WIRE_LOADCHECK = "Cut: bypass load checks. Pulse: clunk platform.",
			WIRE_MOTOR1 = "Cut: change drive speed. Pulse: motor whines.",
			WIRE_MOTOR2 = "Cut: change drive speed. Pulse: motor whines.",
			WIRE_RX = "Cut: block AI and PDA commands. Pulse: radio crackles.",
			WIRE_TX = "Pulse: radio crackles.",
			WIRE_BEACON = "Cut: block beacon navigation. Pulse: radio crackles.",
		),
		/datum/wires/particle_accelerator/control_box = list(
			WIRE_POWER = "Cut: turn off. Mend: turn on. Pulse: toggle power.",
			WIRE_STRENGTH = "Cut or mend: lower strength twice. Pulse: raise strength.",
			WIRE_LIMIT = "Cut: raise limit to 3. Pulse: whirring sound.",
			WIRE_INTERFACE = "Cut: disable controls. Pulse: toggle controls.",
		),
		/datum/wires/quantum_pad = list(
			WIRE_ACTIVATE = "Pulse: activate pad or flash light if panel is open.",
		),
		/datum/wires/radio = list(
			WIRE_SIGNAL = "Pulse: toggle listening and match broadcasting to it.",
			WIRE_RX = "Pulse: toggle listening.",
			WIRE_TX = "Cut: block transmission. Pulse: toggle broadcasting.",
		),
		/datum/wires/rnd = list(
			WIRE_HACK = "Cut: enable hacked mode. Pulse: toggle it.",
			WIRE_DISABLE = "Cut: disable machine. Pulse: toggle it.",
			WIRE_SHOCK = "No cut or pulse effect.",
		),
		/datum/wires/robot = list(
			WIRE_AI = "Cut: disconnect AI. Pulse: select an AI unless emagged.",
			WIRE_CAMERA = "Cut: set camera on. Pulse: toggle camera if codes permit.",
			WIRE_LAWSYNC = "Cut: stop law sync unless deployed. Pulse: sync laws if enabled.",
			WIRE_LOCKDOWN = "Cut: lock down. Pulse: toggle lockdown.",
			WIRE_RESET_MODEL = "Cut or pulse: reset the installed model.",
		),
		/datum/wires/shieldwallgen = list(
			WIRE_ACTIVATE = "Cut: drop shield. Pulse: toggle shield.",
			WIRE_DISABLE = "Cut: lock controls. Pulse: toggle lock.",
			WIRE_SHOCK = "Cut: electrify. Pulse: toggle briefly.",
		),
		/datum/wires/suit_storage_unit = list(
			WIRE_HACK = "Cut: enable super UV. Pulse: toggle super UV.",
			WIRE_SAFETY = "Cut: disable safeties. Pulse: toggle safeties.",
			WIRE_ZAP = "Cut, mend or pulse: risk a shock.",
		),
		/datum/wires/syndicatebomb = list(
			WIRE_BOOM = "Cut: detonate active bomb. Pulse: fake hesitation.",
			WIRE_UNBOLT = "Cut: unanchor bomb. Pulse: spin bolts in place.",
			WIRE_DELAY = "Pulse: add 10 s once while active.",
			WIRE_PROCEED = "Cut: detonate active bomb. Pulse: can shorten fuse.",
			WIRE_ACTIVATE = "Cut: defuse active bomb. Pulse: start or add 10 s once.",
		),
		/datum/wires/tesla_coil = list(
			WIRE_ZAP = "Pulse: trigger a zap.",
		),
		/datum/wires/vending = list(
			WIRE_THROW = "Cut: shoot inventory. Pulse: toggle shooting.",
			WIRE_SHOCK = "Cut: electrify until mended. Pulse: electrify briefly.",
			WIRE_SPEAKER = "Cut: unmute. Mend: mute. Pulse: cycle language.",
			WIRE_CONTRABAND = "Cut or mend: hide extra stock. Pulse: toggle extra stock.",
			WIRE_IDSCAN = "Cut: disable ID scan. Pulse: toggle ID scan.",
		),
	)
	var/device_type = type
	if(istype(src, /datum/wires/airlock/shell))
		if(wire_type == WIRE_TIMING)
			return "Pulse: toggle speed."
		device_type = /datum/wires/airlock
	var/list/device = descriptions[device_type]
	return device?[wire_type] || "Unknown wire effect."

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
	. += "Panel: [panel_open ? "open" : "closed"]"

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
		vv_summary_group(., "#[index]. [beaker.name]", beaker.reagents?.get_vv_summary_data(), beaker.reagents)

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
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data(), beaker?.reagents)

/obj/machinery/cryo_cell/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data(), beaker?.reagents)

/obj/machinery/biogenerator/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data(), beaker?.reagents)

/obj/machinery/reagentgrinder/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data(), beaker?.reagents)

/obj/machinery/computer/pandemic/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data(), beaker?.reagents)

/obj/machinery/chem_master/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data(), beaker?.reagents)

/obj/machinery/chem_heater/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data(), beaker?.reagents)

/obj/machinery/chem_dispenser/get_vv_summary_data()
	. = ..()
	vv_summary_group(., "Beaker", beaker?.reagents?.get_vv_summary_data(), beaker?.reagents)

/obj/machinery/sleeper/get_vv_summary_data()
	. = ..()
	for(var/obj/item/reagent_containers/vial in inserted_vials)
		vv_summary_group(., vial.name, vial.reagents?.get_vv_summary_data(), vial.reagents)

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

/proc/vv_summary_link(datum/owner, datum/target, action, caption, gas_path, wire_color)
	var/params = gas_path ? ";summary_gas=[url_encode("[gas_path]")]" : ""
	if(wire_color)
		params += ";wire_color=[url_encode(wire_color)]"
	return "<a class='vv-btn' data-tip='[action]' href='byond://?_src_=vars;[HrefToken()];[VV_HK_TARGET]=[REF(owner)];[VV_HK_SUMMARY_EDIT]=[action];summary_ref=[REF(target)][params]'>[caption]</a>"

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

/proc/vv_find_summary_target(list/rows, target_ref)
	for(var/list/entry as anything in rows)
		if(!islist(entry) || length(entry) < 3)
			continue
		if(entry[3] && target_ref == REF(entry[3]))
			return entry[3]
		if(islist(entry[2]))
			var/found = vv_find_summary_target(entry[2], target_ref)
			if(found)
				return found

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
	return vv_find_summary_target(get_vv_summary_data(), target_ref)

/// view_var_Topic checks the client's holder and CheckAdminHref before vv_do_topic.
/datum/proc/vv_edit_summary(action, target_ref, gas_type, wire_color)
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
		change = "damage to [organ.damage]"
	else if(istype(target, /datum/wires))
		var/datum/wires/wire_set = target
		if(action == "wire_open" || action == "wire_refresh")
			log_admin("[key_name(usr)] used [action] on [wire_set.holder] ([target_ref]) via VV summary of [src].")
			wire_set.vv_show_wires(src)
			return
		change = vv_edit_wires(wire_set, action, wire_color)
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
		if(action == "clear" || action == "remove_gas" || action == "wire_cut_all")
			message_admins("[key_name_admin(usr)] edited [target] ([target_ref]) via VV summary of [src]: [change].")
		if(istype(target, /datum/wires))
			var/datum/wires/wire_set = target
			if(!QDELETED(wire_set))
				wire_set.vv_refresh_wires(src)
			return
		if(!QDELETED(src) && usr?.client?.holder)
			usr.client.vv_show_variables(src)

/datum/proc/vv_summary_can_apply(datum/target)
	return usr?.client?.holder && check_rights(R_VAREDIT) && !QDELETED(target) && vv_summary_target(REF(target)) == target

/// cut_all() toggles every wire, so preserve existing cuts on partially cut devices.
/datum/wires/proc/vv_cut_all(mob/user)
	if(!length(cut_wires))
		cut_all(user)
		return
	for(var/wire_type in wires)
		if(!is_cut(wire_type))
			cut(wire_type, user)

/datum/proc/vv_edit_wires(datum/wires/target, action, wire_color)
	if(QDELETED(target) || QDELETED(target.holder) || !length(target.colors))
		return
	switch(action)
		if("wire_cut_all")
			if(!vv_confirm("Cut all wires on [target.holder] ([REF(target)])?", "Cut All") || !vv_summary_can_apply(target) || QDELETED(target.holder))
				return
			target.vv_cut_all(usr)
			return "cut all wires"
		if("wire_repair_all")
			target.repair()
			return "repaired all wires"
		if("wire_cut", "wire_mend", "wire_pulse")
			if(!istext(wire_color) || !(wire_color in target.colors))
				return
			var/wire_type = target.get_wire(wire_color)
			if(!istext(wire_type) || !(wire_type in target.wires) || target.is_cut(wire_type) != (action == "wire_mend"))
				return
			var/description = "[wire_color] wire ([wire_type])"
			if(action == "wire_pulse")
				target.pulse(wire_type, usr)
				return "pulsed [description]"
			target.cut(wire_type, usr)
			return "[action == "wire_cut" ? "cut" : "mended"] [description]"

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
			if(!vv_confirm("Clear all reagents?", "Edit reagents") || !vv_summary_can_apply(chemicals))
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
			else if(!vv_confirm("Remove all [gas_names[gas_path]] from this gas mixture?", "Edit atmosphere"))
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
			if(!vv_confirm("Clear all gases?", "Edit atmosphere"))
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
