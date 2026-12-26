/obj/machinery/biogenerator
	name = "biogenerator"
	desc = "Converts plants into biomass, which can be used to construct useful items."
	icon = 'icons/obj/machines/biogenerator.dmi'
	icon_state = "biogen-empty"
	density = TRUE
	use_power = IDLE_POWER_USE
	idle_power_usage = 40
	circuit = /obj/item/circuitboard/machine/biogenerator
	interaction_flags_click = FORBID_TELEKINESIS_REACH

	/// Whether the biogenerator is currently processing biomass or not.
	var/processing = FALSE
	/// The reagent container that is currently inside of the biomass generator. Can be null.
	var/obj/item/reagent_containers/cup/beaker = null
	/// The amount of biomass that's currently stored in the biogenerator.
	var/biomass = 0
	/// The amount by which the biomass consumption will be divided.
	var/efficiency = 1
	/// The conversion factor for nutrient to biomass, and the amount of additional items that will be processed at once per cycle.
	var/productivity = 1
	/// The maximum amount of items the biogenerator can hold for biomass conversion purposes.
	var/max_items = 40
	/// The maximum amount of products that the biogenerator can output at once.
	var/max_output = 10
	/// The research that is stored within this biogenerator.
	var/datum/techweb/stored_research
	/// The different visual categories for the biogenerator, for the tabs.
	var/list/show_categories = list(
		RND_CATEGORY_FOOD,
		RND_CATEGORY_BOTANY_CHEMICALS,
		RND_CATEGORY_ORGANIC_MATERIALS,
	)
	/// Currently selected category in the UI
	var/selected_cat
	/// Cooldown for creating materials
	COOLDOWN_DECLARE(production_cooldown)
	///List of mulchable items inserted into us
	var/list/mulchables = list()

/obj/machinery/biogenerator/Initialize(mapload)
	. = ..()
	GLOB.autounlock_techwebs[/datum/techweb/autounlocking/biogenerator] ||= new /datum/techweb/autounlocking/biogenerator()
	stored_research = GLOB.autounlock_techwebs[/datum/techweb/autounlocking/biogenerator]
	create_reagents(1000)

/obj/machinery/biogenerator/Destroy()
	stored_research = null
	QDEL_NULL(beaker)
	return ..()

/obj/machinery/biogenerator/add_context_self(datum/screentip_context/context, mob/user)
	. = ..()
	if(!isliving(user))
		return
	context.add_left_click_item_action("Insert Plant", /obj/item/shovel)

/obj/machinery/biogenerator/contents_explosion(severity, target)
	..()
	if(beaker)
		switch(severity)
			if(EXPLODE_DEVASTATE)
				SSexplosions.high_mov_atom += beaker
			if(EXPLODE_HEAVY)
				SSexplosions.med_mov_atom += beaker
			if(EXPLODE_LIGHT)
				SSexplosions.low_mov_atom += beaker

/obj/machinery/biogenerator/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == beaker)
		beaker = null
		update_appearance(UPDATE_ICON_STATE)
		ui_update()

/obj/machinery/biogenerator/RefreshParts()
	. = ..()
	var/E = 0
	var/P = 0
	var/max_storage = 40
	for(var/datum/stock_part/matter_bin/B in component_parts)
		P += B.tier
		max_storage = 40 * B.tier
	for(var/datum/stock_part/manipulator/M in component_parts)
		E += M.tier
	efficiency = E
	productivity = P
	max_items = max_storage

/obj/machinery/biogenerator/examine(mob/user)
	. = ..()
	if(in_range(user, src) || isobserver(user))
		. += span_notice("The status display reads: Productivity at <b>[productivity*100]%</b>.<br>Matter consumption reduced by <b>[(efficiency*25)-25]</b>%.<br>Machine can hold up to <b>[max_items]</b> pieces of produce.")

/obj/machinery/biogenerator/update_icon_state()
	. = ..()
	if(panel_open)
		icon_state = "biogen-empty-o"
	else if(!beaker)
		icon_state = "biogen-empty"
	else if(!processing)
		icon_state = "biogen-stand"
	else
		icon_state = "biogen-work"

/obj/machinery/biogenerator/attackby(obj/item/O, mob/living/user, list/modifiers)
	if(user.combat_mode)
		return ..()

	if(processing)
		to_chat(user, span_warning("The biogenerator is currently processing."))
		return

	if(default_deconstruction_screwdriver(user, "biogen-empty-o", "biogen-empty", O))
		if(beaker)
			var/obj/item/reagent_containers/cup/B = beaker
			B.forceMove(drop_location())
			ui_update()
		update_appearance(UPDATE_ICON_STATE)
		return

	if(default_deconstruction_crowbar(O))
		return
	//Reagent holder for sauce dispension
	if(istype(O, /obj/item/reagent_containers/cup))
		. = 1 //no afterattack
		if(!panel_open)
			if(beaker)
				to_chat(user, span_warning("A container is already loaded into the machine."))
			else
				if(!user.transferItemToLoc(O, src))
					return
				beaker = O
				to_chat(user, span_notice("You add the container to the machine."))
				update_appearance(UPDATE_ICON_STATE)
				ui_update()
		else
			to_chat(user, span_warning("Close the maintenance panel first."))
		return
	//Insert foods from bag
	else if(istype(O, /obj/item/storage/bag/plants))
		if(length(mulchables) >= max_items)
			to_chat(user, span_warning("The biogenerator is full! Activate it."))
			ui_update()
			return TRUE //no afterattack
		//Dump bag contents into us
		var/obj/item/storage/bag/plants/PB = O
		var/bag_capacity = length(PB.contents)
		var/successful_transfers = 0
		for(var/obj/item/food/grown/G in PB.contents)
			if(length(mulchables) < max_items && !PB.atom_storage.attempt_remove(G, src))
				continue
			mulchables += G
			successful_transfers += 1
		//Feedback dialogue
		if(successful_transfers >= bag_capacity)
			to_chat(user, span_info("You empty the plant bag into the biogenerator."))
		if(successful_transfers < bag_capacity)
			to_chat(user, span_info("You fill the biogenerator to its capacity."))
		ui_update()
		return TRUE
	//Foods
	else if(istype(O, /obj/item/food/grown))
		if(length(mulchables) >= max_items)
			to_chat(user, span_warning("The biogenerator is full! Activate it."))
		else if(user.transferItemToLoc(O, src))
			mulchables += O
			to_chat(user, span_info("You put [O.name] in [src.name]"))
		ui_update()
		return TRUE
	//Disks
	else if (istype(O, /obj/item/disk/design_disk))
		user.visible_message("[user] begins to load \the [O] in \the [src]...",
			"You begin to load a design from \the [O]...",
			"You hear the chatter of a floppy drive.")
		processing = TRUE
		ui_update()
		var/obj/item/disk/design_disk/D = O
		if(do_after(user, 10, target = src))
			for(var/B in D.blueprints)
				if(B)
					stored_research.add_design(B)
		processing = FALSE
		ui_update()
		return TRUE
	//Inserting plants from spades
	else if(istype(O, /obj/item/shovel))
		for(var/obj/item/potential_plant in O.contents)
			var/datum/component/plant/plant
			plant = potential_plant.GetComponent(/datum/component/plant)
			if(!plant)
				continue
			//Don't overfeed ourselves
			if(length(mulchables) >= max_items)
				to_chat(user, span_warning("The biogenerator is full! Activate it."))
				ui_update()
				return TRUE
			O.vis_contents -= potential_plant
			potential_plant.forceMove(src)
			to_chat(user, span_info("You put [potential_plant.name] in [src.name]"))
			mulchables += potential_plant
		ui_update()
		return ITEM_INTERACT_SUCCESS
	//Invalid Item
	else
		to_chat(user, span_warning("You cannot put this in [src.name]!"))

/obj/machinery/biogenerator/click_alt(mob/living/user)
	eject_beaker(user)
	return CLICK_ACTION_SUCCESS

/**
  * activate: Activates biomass processing and converts all inserted grown products into biomass
  *
  * Arguments:
  * * user The mob starting the biomass processing
  */
/obj/machinery/biogenerator/proc/activate(mob/user)
	if(user.stat != CONSCIOUS)
		return
	if(machine_stat != NONE)
		return
	if(processing)
		to_chat(user, span_warning("The biogenerator is in the process of working."))
		return
	var/S = 0
	//Plants - Split these into 2 FORs for reading
	for(var/obj/item/I in mulchables)
		var/datum/component/plant/plant
		plant = I.GetComponent(/datum/component/plant)
		if(!plant)
			continue
		mulchables -= I
	//If you add multiple of a feature type on a plant, rewrite this code to support that
		//Body
		var/datum/plant_feature/body/body_feature = locate(/datum/plant_feature/body) in plant.plant_features
		S += max(body_feature?.slot_size, 1) * 5
		//Fruit
		var/datum/plant_feature/fruit/fruit_feature = locate(/datum/plant_feature/fruit) in plant.plant_features
		for(var/obj/item/food/grown/fruit in fruit_feature?.fruits)
			mulchables += fruit
		qdel(I)
	//Food items
	for(var/obj/item/food/grown/I in mulchables)
		S += 5
		if(I.reagents?.get_reagent_amount(/datum/reagent/consumable/nutriment) < 0.1)
			biomass += 1 * productivity
			ui_update()
		else
			biomass += I.reagents?.get_reagent_amount(/datum/reagent/consumable/nutriment) * 10 * productivity
			ui_update()
		mulchables -= I
		qdel(I)
	if(S)
		processing = TRUE
		ui_update()
		update_appearance(UPDATE_ICON_STATE)
		playsound(loc, 'sound/machines/blender.ogg', 50, TRUE)
		use_power(S * 30)
		sleep(S + 15 / productivity)
		processing = FALSE
		ui_update()
		update_appearance(UPDATE_ICON_STATE)

/obj/machinery/biogenerator/proc/check_cost(list/materials, multiplier = 1, remove_points = TRUE)
	if(materials.len != 1 || materials[1] != SSmaterials.GetMaterialRef(/datum/material/biomass))
		return FALSE
	if (materials[SSmaterials.GetMaterialRef(/datum/material/biomass)]*multiplier/efficiency > biomass)
		return FALSE
	else
		if(remove_points)
			biomass -= materials[SSmaterials.GetMaterialRef(/datum/material/biomass)]*multiplier/efficiency
			ui_update()
		update_appearance(UPDATE_ICON_STATE)
		return TRUE

/obj/machinery/biogenerator/proc/create_product(datum/design/design, amount)
	if(design.make_reagent)
		if(!beaker)
			return FALSE

		if(beaker.reagents.maximum_volume - beaker.reagents.total_volume < amount)
			say("Warning: Attached container does not have enough free capacity!")
			return FALSE

		if(!check_cost(design.materials, amount))
			return FALSE

		beaker.reagents.add_reagent(design.make_reagent, amount)

	if(design.build_path)
		if(!check_cost(design.materials, amount))
			return FALSE

		var/drop_location = drop_location()
		if(ispath(design.build_path, /obj/item/stack))
			new design.build_path(drop_location, amount)
		else
			for(var/i in 1 to amount)
				new design.build_path(drop_location)

	update_appearance(UPDATE_ICON_STATE)
	return TRUE

/*
 * Eject the current stored beaker either into the user's hands or onto the ground.
 *
 * user - the mob ejecting the beaker
 * silent - whether to give a message to the user that the beaker was ejected.
 */
/obj/machinery/biogenerator/proc/eject_beaker(mob/living/user, silent = FALSE)
	if(!beaker || !can_interact(user))
		return

	var/obj/item/ejected_beaker = beaker
	if(user.put_in_hands(ejected_beaker))
		if(!silent)
			to_chat(user, span_notice("You eject [ejected_beaker] from [src]."))
	else
		if(!silent)
			to_chat(user, span_notice("You eject [ejected_beaker] from [src] onto the ground."))
		ejected_beaker.forceMove(drop_location())

	update_appearance(UPDATE_ICON_STATE)
	ui_update()

/obj/machinery/biogenerator/ui_status(mob/user)
	if(machine_stat & BROKEN || panel_open)
		return UI_CLOSE
	return ..()

/obj/machinery/biogenerator/ui_assets(mob/user)
	return list(
		get_asset_datum(/datum/asset/spritesheet_batched/research_designs),
	)


/obj/machinery/biogenerator/ui_state(mob/user)
	return GLOB.default_state

/obj/machinery/biogenerator/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Biogenerator")
		ui.open()

/obj/machinery/biogenerator/ui_data(mob/user)
	var/list/data = list()
	data["beaker"] = !!beaker
	data["biomass"] = biomass
	data["processing"] = processing
	data["max_output"] = max_output
	data["efficiency"] = efficiency
	data["can_process"] = length(mulchables) ? TRUE : FALSE // I don't want to this to be a number > 1

	if(beaker)
		data["beakerCurrentVolume"] = round(beaker.reagents.total_volume, 0.01)
		data["beakerMaxVolume"] = beaker.volume
		data["reagent_color"] = mix_color_from_reagents(beaker.reagents.reagent_list)

	return data

/obj/machinery/biogenerator/ui_static_data(mob/user)
	var/list/data = list()
	data["categories"] = list()

	var/list/categories = show_categories.Copy()
	for(var/category in categories)
		categories[category] = list()

	for(var/design_path in stored_research.researched_designs)
		var/datum/design/design = SSresearch.techweb_designs[design_path]
		for(var/category in categories)
			if(category in design.category)
				categories[category] += design

	for(var/category, category_designs in categories)
		var/list/cat = list(
			"name" = category,
			"items" = (category == selected_cat ? list() : null))

		for(var/datum/design/design as anything in category_designs)
			cat["items"] += list(list(
				"path" = design.type,
				"name" = design.name,
				"icon" = design.asset_id,
				"is_reagent" = !isnull(design.make_reagent),
				"cost" = design.materials[SSmaterials.GetMaterialRef(/datum/material/biomass)] / efficiency,
			))
		data["categories"] += list(cat)

	return data

/obj/machinery/biogenerator/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("activate")
			activate(usr)
			return TRUE
		if("eject")
			eject_beaker(usr)
			return TRUE
		if("create")
			var/design_path = text2path(params["design_path"])
			if(!design_path)
				return

			if(!stored_research.researched_designs[design_path])
				return

			var/datum/design/design = SSresearch.techweb_designs[design_path]
			if(!istype(design))
				stack_trace("Invalid design path ([design_path]) passed into biogenerator ui_act()")
				return

			var/amount = text2num(params["amount"])
			if(!amount)
				return
			amount = clamp(amount, 1, (design.make_reagent && beaker ? beaker.reagents.maximum_volume - beaker.reagents.total_volume : max_output))

			if(!COOLDOWN_FINISHED(src, production_cooldown))
				say("Warning: Biogenerator is cooling down.")
				return
			COOLDOWN_START(src, production_cooldown, 5 SECONDS)
			create_product(design, amount)
			return TRUE
		if("select")
			selected_cat = params["category"]
			return TRUE
