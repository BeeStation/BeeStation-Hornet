#define REAGENTS_BASE_VOLUME 100 // actual volume is REAGENTS_BASE_VOLUME plus REAGENTS_BASE_VOLUME * rating for each matterbin

/obj/machinery/smoke_machine
	name = "smoke machine"
	desc = "A machine with a centrifuge installed into it. It produces smoke with any reagents you put into the machine."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "smoke0"
	density = TRUE
	circuit = /obj/item/circuitboard/machine/smoke_machine

	///Divided against the amount of smoke to produce. Higher values equals lesser amount of reagents consumed to create smoke
	var/efficiency = 20
	///Is this machine on or off
	var/on = FALSE
	var/cooldown = 0
	var/useramount = 30 // Last used amount
	///Higher values mean larger smoke puffs but also more power & reagents consumed
	var/setting = 1
	///Max setting acheived from upgraded capacitors
	var/max_range = 3

/datum/effect_system/smoke_spread/chem/smoke_machine/set_up(datum/reagents/carry, number = 1, efficiency = 10, location, silent = FALSE, cardinals_only = TRUE)
	amount = number
	carry.trans_to(chemholder, 20, copy_only = TRUE)
	carry.remove_all(amount * 16 / efficiency)
	src.location = location
	src.circle = cardinals_only

/datum/effect_system/smoke_spread/chem/smoke_machine
	effect_type = /obj/effect/particle_effect/smoke/chem/smoke_machine

/obj/effect/particle_effect/smoke/chem/smoke_machine
	opaque = FALSE
	alpha = 100

/obj/machinery/smoke_machine/Initialize(mapload)
	. = ..()
	create_reagents(REAGENTS_BASE_VOLUME)
	AddComponent(/datum/component/plumbing/simple_demand)
	for(var/datum/stock_part/matter_bin/B in component_parts)
		reagents.maximum_volume += REAGENTS_BASE_VOLUME * B.tier

	AddElement(/datum/element/simple_rotation)
	update_appearance() //so the input/output pipes will overlay properly during init

/obj/machinery/smoke_machine/update_icon()
	if((!is_operational) || (!on) || (reagents.total_volume == 0))
		if (panel_open)
			icon_state = "smoke0-o"
		else
			icon_state = "smoke0"
	else
		icon_state = "smoke1"
	return ..()

/obj/machinery/smoke_machine/RefreshParts()
	. = ..()

	//new capacity to store reagents from matter bins
	var/new_volume = REAGENTS_BASE_VOLUME
	for(var/datum/stock_part/matter_bin/B in component_parts)
		new_volume += REAGENTS_BASE_VOLUME * B.tier
	if(!reagents)
		create_reagents(new_volume)
	reagents.maximum_volume = new_volume
	if(new_volume < reagents.total_volume)
		reagents.expose(loc, TOUCH) // if someone manages to downgrade it without deconstructing
		reagents.clear_reagents()

	//new efficiency from capacitors
	efficiency = 9
	for(var/datum/stock_part/capacitor/capacitor in component_parts)
		efficiency += capacitor.tier

	//new maximum range
	max_range = 1
	for(var/datum/stock_part/manipulator/manipulator in component_parts)
		max_range += manipulator.tier
	max_range = max(3, max_range)

/obj/machinery/smoke_machine/process()
	..()
	if(!is_operational)
		return
	if(reagents.total_volume == 0)
		on = FALSE
		update_icon()
		return
	var/turf/T = get_turf(src)
	var/smoke_test = locate(/obj/effect/particle_effect/smoke) in T
	if(on && !smoke_test)
		update_icon()
		var/datum/effect_system/smoke_spread/chem/smoke_machine/smoke = new()
		smoke.set_up(reagents, setting*3, efficiency, T)
		smoke.start()

/obj/machinery/smoke_machine/attackby(obj/item/I, mob/user, list/modifiers)
	add_fingerprint(user)
	if(istype(I, /obj/item/reagent_containers) && I.is_open_container())
		var/obj/item/reagent_containers/RC = I
		var/units = RC.reagents.trans_to(src, RC.amount_per_transfer_from_this, transferred_by = user)
		if(units)
			to_chat(user, span_notice("You transfer [units] units of the solution to [src]."))
			return
	if(default_unfasten_wrench(user, I, 40))
		on = FALSE
		return
	if(default_deconstruction_screwdriver(user, "smoke0-o", "smoke0", I))
		return
	if(default_deconstruction_crowbar(I))
		return
	return ..()

/obj/machinery/smoke_machine/deconstruct()
	reagents.expose(loc, TOUCH)
	reagents.clear_reagents()
	return ..()


/obj/machinery/smoke_machine/ui_state(mob/user)
	return GLOB.default_state

/obj/machinery/smoke_machine/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "SmokeMachine")
		ui.open()
		ui.set_autoupdate(TRUE) // Tank contents, particularly plumbing

/obj/machinery/smoke_machine/ui_data(mob/user)
	var/data = list()
	var/TankContents[0]
	var/TankCurrentVolume = 0
	for(var/datum/reagent/R in reagents.reagent_list)
		TankContents.Add(list(list("name" = R.name, "volume" = R.volume))) // list in a list because Byond merges the first list...
		TankCurrentVolume += R.volume
	data["TankContents"] = TankContents
	data["isTankLoaded"] = reagents.total_volume ? TRUE : FALSE
	data["TankCurrentVolume"] = reagents.total_volume ? reagents.total_volume : null
	data["TankMaxVolume"] = reagents.maximum_volume
	data["active"] = on
	data["setting"] = setting
	data["maxSetting"] = max_range
	return data

/obj/machinery/smoke_machine/ui_act(action, params)
	if(..() || !anchored)
		return
	switch(action)
		if("purge")
			reagents.clear_reagents()
			update_icon()
			. = TRUE
		if("setting")
			var/amount = text2num(params["amount"])
			if(amount in 1 to max_range)
				setting = amount
				. = TRUE
		if("power")
			on = !on
			update_icon()
			. = TRUE
			if(on)
				message_admins("[ADMIN_LOOKUPFLW(usr)] activated a smoke machine that contains [english_list(reagents.reagent_list)] at [ADMIN_VERBOSEJMP(src)].")
				log_game("[key_name(usr)] activated a smoke machine that contains [english_list(reagents.reagent_list)] at [AREACOORD(src)].")
				log_combat(usr, src, "has activated [src] which contains [english_list(reagents.reagent_list)] at [AREACOORD(src)].")

#undef REAGENTS_BASE_VOLUME
