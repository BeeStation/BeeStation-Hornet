/obj/machinery/dna_scannernew
	interaction_flags_mouse_drop = NEED_DEXTERITY
	name = "\improper DNA scanner"
	desc = "It scans DNA structures."
	icon = 'icons/obj/machines/cloning.dmi'
	icon_state = "scanner"
	base_icon_state = "scanner"
	density = TRUE
	obj_flags = parent_type::obj_flags | BLOCKS_CONSTRUCTION // Becomes undense when the door is open
	use_power = IDLE_POWER_USE
	idle_power_usage = 50
	active_power_usage = 300
	occupant_typecache = list(/mob/living, /obj/item/bodypart/head, /obj/item/organ/brain)
	circuit = /obj/item/circuitboard/machine/clonescanner
	var/locked = FALSE
	var/damage_coeff
	var/scan_level
	var/precision_coeff
	var/message_cooldown
	var/breakout_time = 2 MINUTES
	var/ignore_id = FALSE
	var/obj/machinery/computer/scan_consolenew/linked_console = null

/obj/machinery/dna_scannernew/Initialize(mapload)
	. = ..()
	wires = new /datum/wires/dna_scanner(src)

/obj/machinery/dna_scannernew/RefreshParts()
	. = ..()
	scan_level = 0
	damage_coeff = 0
	precision_coeff = 0
	for(var/datum/stock_part/scanning_module/scanning_module in component_parts)
		scan_level += scanning_module.tier
	for(var/datum/stock_part/matter_bin/M in component_parts)
		precision_coeff = M.tier
	for(var/datum/stock_part/micro_laser/P in component_parts)
		damage_coeff = P.tier
	linked_console?.calculate_timeouts()

/obj/machinery/dna_scannernew/examine(mob/user)
	. = ..()
	if(in_range(user, src) || isobserver(user))
		. += span_notice("The status display reads: Radiation pulse accuracy increased by factor <b>[precision_coeff**2]</b>.<br>Radiation pulse damage decreased by factor <b>[damage_coeff**2]</b>.")
		if(scan_level >= 3)
			. += span_notice("Scanner has been upgraded to support autoprocessing.")

/obj/machinery/dna_scannernew/update_icon_state()
	. = ..()
	//no power or maintenance
	if(machine_stat & (NOPOWER|BROKEN))
		icon_state = "[base_icon_state][state_open ? "_open" : ""]_unpowered"
		return
	if(occupant)
		icon_state = "[base_icon_state]_occupied"
		return
	icon_state = "[base_icon_state][state_open ? "_open" : ""]"

/obj/machinery/dna_scannernew/update_overlays()
	. = ..()
	if((machine_stat & MAINT) || panel_open)
		. += "maintenance"
	if(!(machine_stat & (NOPOWER|BROKEN)) && locked)
		. += "locked"

/obj/machinery/dna_scannernew/proc/toggle_open(mob/user)
	if(locked)
		to_chat(user, span_notice("The bolts are locked down, securing the door [state_open ? "open" : "shut"]."))
		return

	if(state_open)
		close_machine()
		return

	open_machine()

/obj/machinery/dna_scannernew/container_resist(mob/living/user)
	if(!locked)
		open_machine()
		return
	user.changeNext_move(CLICK_CD_BREAKOUT)
	user.last_special = world.time + CLICK_CD_BREAKOUT
	user.visible_message(span_notice("You see [user] kicking against the door of [src]!"), \
		span_notice("You lean on the back of [src] and start pushing the door open... (this will take about [DisplayTimeText(breakout_time)].)"), \
		span_italics("You hear a metallic creaking from [src]."))
	if(do_after(user,(breakout_time), target = src))
		if(!user || user.stat != CONSCIOUS || user.loc != src || state_open || !locked)
			return
		locked = FALSE
		user.visible_message(span_warning("[user] successfully broke out of [src]!"), \
			span_notice("You successfully break out of [src]!"))
		open_machine()

/obj/machinery/dna_scannernew/close_machine(atom/movable/target, density_to_set = TRUE)
	if(!state_open)
		return
	. = ..()
	if(iscarbon(occupant))
		linked_console?.on_scanner_close()
	// Sealed with someone inside is the only time this thing is actually scanning.
	update_use_power(occupant ? ACTIVE_POWER_USE : IDLE_POWER_USE)
	playsound(src, 'goon/sounds/machines/sleeper_close.ogg', 50, TRUE)

/obj/machinery/dna_scannernew/open_machine(drop = TRUE, density_to_set = FALSE)
	if(state_open)
		return
	. = ..()
	linked_console?.on_scanner_open()
	update_use_power(IDLE_POWER_USE)

/obj/machinery/dna_scannernew/relaymove(mob/living/user, direction)
	if(user.stat || (locked && !state_open))
		if(message_cooldown <= world.time)
			message_cooldown = world.time + 50
			to_chat(user, span_warning("[src]'s door won't budge!"))
		return
	open_machine()

/obj/machinery/dna_scannernew/screwdriver_act(mob/living/user, obj/item/tool)
	if(default_deconstruction_screwdriver(user, icon_state, icon_state, tool)) //sent icon_state is irrelevant...
		update_appearance(UPDATE_ICON)
		return ITEM_INTERACT_SUCCESS
	return ITEM_INTERACT_BLOCKING

/obj/machinery/dna_scannernew/crowbar_act(mob/living/user, obj/item/tool)
	if(default_pry_open(tool))
		return ITEM_INTERACT_SUCCESS
	if(default_deconstruction_crowbar(tool))
		return ITEM_INTERACT_SUCCESS
	return ITEM_INTERACT_BLOCKING

/obj/machinery/dna_scannernew/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	. = ..()
	if(. & ITEM_INTERACT_ANY_BLOCKER)
		return
	if(panel_open && is_wire_tool(tool))
		wires.interact(user)

/obj/machinery/dna_scannernew/interact(mob/user)
	toggle_open(user)

/obj/machinery/dna_scannernew/mouse_drop_receive(atom/target, mob/user, params)
	if(!iscarbon(target) || locked)
		return
	close_machine(target)

/obj/machinery/dna_scannernew/proc/shock(mob/user, prb)
	if(machine_stat & (BROKEN|NOPOWER))		// unpowered, no shock
		return FALSE
	if(!prob(prb))
		return FALSE
	do_sparks(5, TRUE, src)
	var/check_range = TRUE
	if(electrocute_mob(user, get_area(src), src, 0.7, check_range))
		return TRUE
	else
		return FALSE

/obj/machinery/dna_scannernew/proc/reset(wire)
	switch(wire)
		if(WIRE_IDSCAN)
			ignore_id = FALSE
		if(WIRE_BOLTS)
			locked = FALSE
			update_appearance(UPDATE_OVERLAYS)

//This is only called by the scanner. if you ever want to use this outside of that context you'll need to refactor things a bit
/obj/machinery/dna_scannernew/proc/set_linked_console(new_console)
	if(linked_console)
		UnregisterSignal(linked_console, COMSIG_QDELETING)
	linked_console = new_console
	if(linked_console)
		RegisterSignal(linked_console, COMSIG_QDELETING, PROC_REF(react_to_console_del))

/obj/machinery/dna_scannernew/proc/react_to_console_del(datum/source)
	SIGNAL_HANDLER
	set_linked_console(null)
