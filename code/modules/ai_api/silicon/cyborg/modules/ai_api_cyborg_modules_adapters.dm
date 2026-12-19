/// Hypospray and shaker modules: the reagent to dispense, which the item asks for with an input list.
/datum/ai_api_cyborg_item_adapter/reagent_dispenser
	handled_types = list(/obj/item/reagent_containers/borghypo)

/datum/ai_api_cyborg_item_adapter/reagent_dispenser/get_options(obj/item/reagent_containers/borghypo/hypo, mob/living/silicon/robot/borg)
	return sort_list(assoc_to_keys(hypo.reagent_names))

/datum/ai_api_cyborg_item_adapter/reagent_dispenser/get_current_option(obj/item/reagent_containers/borghypo/hypo, mob/living/silicon/robot/borg)
	var/datum/reagent/current = GLOB.chemical_reagents_list[hypo.reagent_ids[hypo.mode]]
	return current?.name

/// Does what the item's attack_self does once a reagent is chosen.
/datum/ai_api_cyborg_item_adapter/reagent_dispenser/set_option(obj/item/reagent_containers/borghypo/hypo, mob/living/silicon/robot/borg, option)
	var/chosen_reagent = hypo.modes[hypo.reagent_names[option]]
	if(!chosen_reagent)
		return FALSE
	hypo.mode = chosen_reagent
	playsound(hypo.loc, 'sound/effects/pop.ogg', 50, 0)
	var/datum/reagent/reagent = GLOB.chemical_reagents_list[hypo.reagent_ids[hypo.mode]]
	to_chat(borg, span_notice("[hypo] is now dispensing '[reagent.name]'."))
	return TRUE

/// Energy guns with several firing modes: the radial-free select switch, which the gun cycles through.
/datum/ai_api_cyborg_item_adapter/energy_gun
	handled_types = list(/obj/item/gun/energy)

/// Returns whether the gun lets its user pick a firing mode, as its attack_self checks.
/datum/ai_api_cyborg_item_adapter/energy_gun/proc/can_pick_mode(obj/item/gun/energy/gun)
	return length(gun.ammo_type) > 1 && gun.can_select

/datum/ai_api_cyborg_item_adapter/energy_gun/get_options(obj/item/gun/energy/gun, mob/living/silicon/robot/borg)
	var/list/options = list()
	if(!can_pick_mode(gun))
		return options
	for(var/obj/item/ammo_casing/energy/shot as anything in gun.ammo_type)
		if(shot.select_name)
			options |= shot.select_name
	return options

/datum/ai_api_cyborg_item_adapter/energy_gun/get_current_option(obj/item/gun/energy/gun, mob/living/silicon/robot/borg)
	var/obj/item/ammo_casing/energy/shot = gun.ammo_type[gun.select]
	return shot?.select_name

/// Cycles the gun's own select_fire until the mode is the wanted one, the way repeated use of the gun would.
/datum/ai_api_cyborg_item_adapter/energy_gun/set_option(obj/item/gun/energy/gun, mob/living/silicon/robot/borg, option)
	if(!can_pick_mode(gun))
		return FALSE
	for(var/attempt in 1 to length(gun.ammo_type))
		var/obj/item/ammo_casing/energy/shot = gun.ammo_type[gun.select]
		if(shot.select_name == option)
			return TRUE
		gun.select_fire(borg)
	var/obj/item/ammo_casing/energy/final_shot = gun.ammo_type[gun.select]
	return final_shot.select_name == option

/// Rapid construction devices: what the device builds, which it asks for with a radial menu.
/datum/ai_api_cyborg_item_adapter/construction_device
	handled_types = list(/obj/item/construction/rcd)

/// Option name to the construction mode it selects, for the modes every RCD has.
/datum/ai_api_cyborg_item_adapter/construction_device/proc/get_basic_modes()
	RETURN_TYPE(/list)
	var/static/list/basic_modes = list(
		"Floors & Walls" = RCD_FLOORWALL,
		"Airlock" = RCD_AIRLOCK,
		"Grilles & Windows" = RCD_WINDOWGRILLE,
	)
	return basic_modes

/// Returns the option name to construction mode for the modes this device offers, as its radial menu does.
/datum/ai_api_cyborg_item_adapter/construction_device/proc/get_modes(obj/item/construction/rcd/device)
	var/list/modes = get_basic_modes().Copy()
	if(device.upgrade & RCD_UPGRADE_FRAMES)
		modes["Machine Frames"] = RCD_MACHINE
		modes["Ladders"] = RCD_LADDER
	if(device.upgrade & RCD_UPGRADE_FURNISHING)
		modes["Furnishing"] = RCD_FURNISHING
	return modes

/datum/ai_api_cyborg_item_adapter/construction_device/get_options(obj/item/construction/rcd/device, mob/living/silicon/robot/borg)
	var/list/options = assoc_to_keys(get_modes(device))
	if(device.construction_mode == RCD_WINDOWGRILLE)
		options += "Change Window Glass"
		options += "Change Window Size"
	return options

/datum/ai_api_cyborg_item_adapter/construction_device/get_current_option(obj/item/construction/rcd/device, mob/living/silicon/robot/borg)
	var/list/modes = get_modes(device)
	for(var/option in modes)
		if(modes[option] == device.construction_mode)
			return option
	return null

/// Does what the item's attack_self does once an option is chosen.
/datum/ai_api_cyborg_item_adapter/construction_device/set_option(obj/item/construction/rcd/device, mob/living/silicon/robot/borg, option)
	if(device.construction_mode == RCD_WINDOWGRILLE)
		switch(option)
			if("Change Window Glass")
				device.toggle_window_glass(borg)
				return TRUE
			if("Change Window Size")
				device.toggle_window_size(borg)
				return TRUE
	var/list/modes = get_modes(device)
	if(isnull(modes[option]))
		return FALSE
	device.construction_mode = modes[option]
	playsound(device, 'sound/effects/pop.ogg', 50, FALSE)
	to_chat(borg, span_notice("You change RCD's mode to '[option]'."))
	return TRUE

/// The option of a storage apparatus that lets go of what it holds, as its alt-click does.
#define AI_API_APPARATUS_DROP_OPTION "Drop held item"

/// Storage apparatuses (container, circuit, service grasper): dropping what they hold, which a player does with alt-click.
/datum/ai_api_cyborg_item_adapter/storage_apparatus
	handled_types = list(/obj/item/borg/apparatus)

/datum/ai_api_cyborg_item_adapter/storage_apparatus/get_options(obj/item/borg/apparatus/apparatus, mob/living/silicon/robot/borg)
	return apparatus.stored ? list(AI_API_APPARATUS_DROP_OPTION) : list()

/datum/ai_api_cyborg_item_adapter/storage_apparatus/get_current_option(obj/item/borg/apparatus/apparatus, mob/living/silicon/robot/borg)
	return apparatus.stored ? "holding [apparatus.stored.name]" : "empty"

/// Puts what the apparatus holds on the floor where the cyborg is.
/datum/ai_api_cyborg_item_adapter/storage_apparatus/set_option(obj/item/borg/apparatus/apparatus, mob/living/silicon/robot/borg, option)
	if(option != AI_API_APPARATUS_DROP_OPTION || !apparatus.stored)
		return FALSE
	apparatus.stored.forceMove(borg.drop_location())
	return TRUE

#undef AI_API_APPARATUS_DROP_OPTION
