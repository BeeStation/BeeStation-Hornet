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

	var/processing = FALSE
	var/obj/item/reagent_containers/cup/beaker = null
	var/points = 0
	var/efficiency = 0
	var/productivity = 0
	var/max_items = 40
	var/datum/techweb/stored_research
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

/obj/machinery/biogenerator/handle_atom_del(atom/A)
	..()
	if(A == beaker)
		beaker = null
		update_icon()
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

/obj/machinery/biogenerator/on_reagent_change(changetype)			//When the reagents change, change the icon as well.
	update_icon()

/obj/machinery/biogenerator/update_icon()
	if(panel_open)
		icon_state = "biogen-empty-o"
	else if(!src.beaker)
		icon_state = "biogen-empty"
	else if(!src.processing)
		icon_state = "biogen-stand"
	else
		icon_state = "biogen-work"
	return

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
			beaker = null
			ui_update()
		update_icon()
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
				update_icon()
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
	detach(user)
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
			points += 1 * productivity
			ui_update()
		else
			points += I.reagents?.get_reagent_amount(/datum/reagent/consumable/nutriment) * 10 * productivity
			ui_update()
		mulchables -= I
		qdel(I)
	if(S)
		processing = TRUE
		ui_update()
		update_icon()
		playsound(loc, 'sound/machines/blender.ogg', 50, TRUE)
		use_power(S * 30)
		sleep(S + 15 / productivity)
		processing = FALSE
		ui_update()
		update_icon()

/obj/machinery/biogenerator/proc/check_cost(list/materials, multiplier = 1, remove_points = TRUE)
	if(materials.len != 1 || materials[1] != SSmaterials.GetMaterialRef(/datum/material/biomass))
		return FALSE
	if (materials[SSmaterials.GetMaterialRef(/datum/material/biomass)]*multiplier/efficiency > points)
		return FALSE
	else
		if(remove_points)
			points -= materials[SSmaterials.GetMaterialRef(/datum/material/biomass)]*multiplier/efficiency
			ui_update()
		update_icon()
		return TRUE

/obj/machinery/biogenerator/proc/check_container_volume(list/reagents, multiplier = 1)
	if(beaker.reagents.total_volume + (values_sum(reagents) * multiplier) > beaker.reagents.maximum_volume)
		return FALSE
	return TRUE

/obj/machinery/biogenerator/proc/create_product(datum/design/D, amount)
	if(!beaker || !loc)
		return FALSE

	if(ispath(D.build_path, /obj/item/stack))
		if(LAZYLEN(D.make_reagents) && !check_container_volume(D.make_reagents, amount))
			return FALSE
		if(!check_cost(D.materials, amount))
			return FALSE

		new D.build_path(drop_location(), amount)
		for(var/produced_reagent, reagent_amount in D.make_reagents)
			beaker.reagents.add_reagent(produced_reagent, reagent_amount * amount)
	else
		var/i = amount
		while(i > 0)
			if(LAZYLEN(D.make_reagents) && !check_container_volume(D.make_reagents))
				say("Warning: Attached container does not have enough free capacity!")
				return .
			if(!check_cost(D.materials))
				return .
			if(D.build_path)
				new D.build_path(loc)
			for(var/produced_reagent, reagent_amount in D.make_reagents)
				beaker.reagents.add_reagent(produced_reagent, reagent_amount)
			. = 1
			--i
	update_icon()
	return .

/obj/machinery/biogenerator/proc/detach()
	if(beaker)
		beaker.forceMove(drop_location())
		beaker = null
		update_icon()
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
	data["biomass"] = points
	data["processing"] = processing
	if(length(mulchables))
		data["can_process"] = TRUE
	else
		data["can_process"] = FALSE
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
				"is_reagent" = !!LAZYLEN(design.make_reagents),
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
		if("detach")
			detach(usr)
			return TRUE
		if("create")
			var/design_path = text2path(params["design_path"])
			if(!stored_research.researched_designs[design_path])
				return

			var/datum/design/design = SSresearch.techweb_designs[design_path]
			if(!istype(design))
				stack_trace("Invalid design path ([design_path]) passed into biogenerator ui_act()")
				return

			var/amount = text2num(params["amount"])
			if(amount > 10)
				log_href_exploit(usr, " attempted to create [amount] of [params["id"]] in the biogenerator. Setting it to 10.")
			amount = clamp(amount, 1, 10)

			if(!COOLDOWN_FINISHED(src, production_cooldown))
				say("Warning: Biogenerator is cooling down.")
				return
			COOLDOWN_START(src, production_cooldown, 5 SECONDS)
			create_product(design, amount)
			return TRUE
		if("select")
			selected_cat = params["category"]
			return TRUE
