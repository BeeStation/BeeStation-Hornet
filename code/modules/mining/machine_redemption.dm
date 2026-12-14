/**********************Ore Redemption Unit**************************/
//Turns all the various mining machines into a single unit to speed up mining and establish a point system

/obj/machinery/mineral/ore_redemption
	name = "ore redemption machine"
	desc = "A machine that accepts ore and instantly transforms it into workable material sheets. Points for ore are generated based on type and can be redeemed at a mining equipment vendor."
	icon = 'icons/obj/machines/mining_machines.dmi'
	icon_state = "ore_redemption"
	density = TRUE
	input_dir = NORTH
	output_dir = SOUTH
	req_access = list(ACCESS_MINERAL_STOREROOM)
	circuit = /obj/item/circuitboard/machine/ore_redemption
	needs_item_input = TRUE
	processing_flags = START_PROCESSING_MANUALLY

	layer = BELOW_OBJ_LAYER
	var/stored_points = 0
	var/ore_multiplier = 1
	var/list/ore_values = list(/datum/material/iron = 2, /datum/material/glass = 2, /datum/material/copper = 6, /datum/material/plasma = 19,  /datum/material/silver = 20, /datum/material/gold = 23, /datum/material/titanium = 38, /datum/material/uranium = 38, /datum/material/diamond = 63, /datum/material/bluespace = 63, /datum/material/bananium = 63)
	/// Variable that holds a timer which is used for callbacks to `send_console_message()`. Used for preventing multiple calls to this proc while the ORM is eating a stack of ores.
	var/console_notify_timer
	var/datum/techweb/stored_research
	var/datum/component/remote_materials/materials

/obj/machinery/mineral/ore_redemption/Initialize(mapload)
	. = ..()
	GLOB.autounlock_techwebs[/datum/techweb/autounlocking/smelter] ||= new /datum/techweb/autounlocking/smelter()
	stored_research = GLOB.autounlock_techwebs[/datum/techweb/autounlocking/smelter]
	materials = AddComponent(/datum/component/remote_materials, "orm", mapload, mat_container_flags=BREAKDOWN_FLAGS_ORM)

/obj/machinery/mineral/ore_redemption/Destroy()
	stored_research = null
	custom_materials = null
	return ..()

/obj/machinery/mineral/ore_redemption/RefreshParts()
	. = ..()
	var/ore_multiplier_temp = 1
	for(var/datum/stock_part/matter_bin/B in component_parts)
		ore_multiplier_temp = 0.65 + (0.35 * B.tier)
	for(var/datum/stock_part/micro_laser/L in component_parts)
		ore_multiplier_temp += (0.25 * L.tier)
	ore_multiplier = min(round(ore_multiplier_temp, 0.01), 3) // i dont want that stupid 0.05 in my text

/obj/machinery/mineral/ore_redemption/examine(mob/user)
	. = ..()
	if(in_range(user, src) || isobserver(user))
		. += span_notice("The status display reads: Smelting <b>[ore_multiplier]</b> sheet(s) per piece of ore.")
	if(panel_open)
		. += span_notice("Alt-click to rotate the input and output direction.")

/obj/machinery/mineral/ore_redemption/proc/smelt_ore(obj/item/stack/ore/O, mob/user)
	if(QDELETED(O))
		return
	var/datum/component/material_container/mat_container = materials.mat_container
	if (!mat_container)
		return

	console_notify_timer = null

	if(O.refined_type == null)
		return

	var/material_amount = mat_container.get_item_material_amount(O, BREAKDOWN_FLAGS_ORM)

	if(!material_amount)
		qdel(O) //no materials, incinerate it

	else if(!mat_container.has_space(material_amount * O.amount)) //if there is no space, eject it
		unload_mineral(O)

	else
		if(O?.refined_type)
			stored_points += O.points * O.amount
		var/list/stack_materials = O.get_material_composition(BREAKDOWN_FLAGS_ORM)
		var/input_ore_amount = O.amount
		var/output_sheet_amount = input_ore_amount * ore_multiplier
		var/list/materials_per_sheet = list()
		for(var/datum/material/material as anything in stack_materials & mat_container.materials)
			materials_per_sheet[material] = stack_materials[material] / input_ore_amount
		mat_container.insert_item(O, ore_multiplier, breakdown_flags=BREAKDOWN_FLAGS_ORM) //insert it
		materials.silo_log(src, "smelted", output_sheet_amount, "sheets", materials_per_sheet, user)
		qdel(O)

/obj/machinery/mineral/ore_redemption/proc/can_smelt_alloy(datum/design/D)
	var/datum/component/material_container/mat_container = materials.mat_container
	if(!mat_container || LAZYLEN(D.make_reagents))
		return FALSE

	var/build_amount = 0

	for(var/mat, amount in D.materials)
		var/datum/material/redemption_mat_amount = mat_container.materials[mat]

		if(!amount || !redemption_mat_amount)
			return FALSE

		var/smeltable_sheets = floor(redemption_mat_amount / amount)

		if(!smeltable_sheets)
			return FALSE

		if(!build_amount)
			build_amount = smeltable_sheets

		build_amount = min(build_amount, smeltable_sheets)

	return build_amount

/obj/machinery/mineral/ore_redemption/proc/process_ores(list/ores_to_process, mob/user)
	for(var/ore in ores_to_process)
		smelt_ore(ore, user)

/obj/machinery/mineral/ore_redemption/proc/send_console_message()
	var/datum/component/material_container/mat_container = materials.mat_container
	if(!mat_container || !is_station_level(z))
		return

	console_notify_timer = null

	var/area/A = get_area(src)
	var/msg = "Now available in [A]:<br>"

	var/has_minerals = FALSE

	for(var/mat in mat_container.materials)
		var/datum/material/M = mat
		var/mineral_amount = mat_container.materials[mat] / MINERAL_MATERIAL_AMOUNT
		if(mineral_amount)
			has_minerals = TRUE
		msg += "[capitalize(M.name)]: [mineral_amount] sheets<br>"

	if(!has_minerals)
		return

	var/datum/signal/subspace/messaging/rc/signal = new(src, list(
		"ore_update" = TRUE,
		"sender" = "Ore Redemption Machine",
		"message" = msg,
		"verified" = "<font color='green'><b>Verified by Ore Redemption Machine</b></font>",
		"priority" = REQ_NORMAL_MESSAGE_PRIORITY
	))
	signal.send_to_receivers()

/obj/machinery/mineral/ore_redemption/pickup_item(datum/source, atom/movable/target, atom/oldLoc)
	if(QDELETED(target))
		return
	if(!materials.mat_container || panel_open || !powered())
		return

	if(istype(target, /obj/structure/ore_box))
		var/obj/structure/ore_box/box = target
		process_ores(box.contents, box.pulledby)
		box.ui_update()
	else if(istype(target, /obj/item/stack/ore))
		var/obj/item/stack/ore/O = target
		var/mob/user = O.pulledby
		smelt_ore(O, user)
	else
		return

	if(!console_notify_timer)
		// gives 5 seconds for a load of ores to be sucked up by the ORM before it sends out request console notifications. This should be enough time for most deposits that people make
		console_notify_timer = addtimer(CALLBACK(src, PROC_REF(send_console_message)), 5 SECONDS)

/obj/machinery/mineral/ore_redemption/default_unfasten_wrench(mob/user, obj/item/I)
	. = ..()
	if(!.)
		return
	if(anchored)
		register_input_turf() // someone just wrenched us down, re-register the turf
	else
		unregister_input_turf() // someone just un-wrenched us, unregister the turf

/obj/machinery/mineral/ore_redemption/attackby(obj/item/W, mob/user, list/modifiers)
	if(default_unfasten_wrench(user, W))
		return
	if(default_deconstruction_screwdriver(user, "ore_redemption-open", "ore_redemption", W))
		updateUsrDialog()
		return
	if(default_deconstruction_crowbar(W))
		return

	if(!powered())
		if(istype(W, /obj/item/stack/ore))
			return COMPONENT_CANCEL_ATTACK_CHAIN
		return ..()

	var/obj/item/stack/ore/O = W
	if(istype(O))
		if(isnull(O.refined_type))
			to_chat(user, span_notice("[O] has already been refined!"))
			return
		smelt_ore(O, user)
		return COMPONENT_CANCEL_ATTACK_CHAIN
	return ..()

/obj/machinery/mineral/ore_redemption/click_alt(mob/living/user)
	if(!panel_open)
		return CLICK_ACTION_BLOCKING
	input_dir = turn(input_dir, -90)
	output_dir = turn(output_dir, -90)
	to_chat(user, span_notice("You change [src]'s I/O settings, setting the input to [dir2text(input_dir)] and the output to [dir2text(output_dir)]."))
	unregister_input_turf() // someone just rotated the input and output directions, unregister the old turf
	register_input_turf() // register the new one
	return CLICK_ACTION_SUCCESS


/obj/machinery/mineral/ore_redemption/ui_state(mob/user)
	return GLOB.default_state

/obj/machinery/mineral/ore_redemption/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "OreRedemptionMachine")
		ui.open()
		ui.set_autoupdate(TRUE) // Material amounts

/obj/machinery/mineral/ore_redemption/ui_data(mob/user)
	var/list/data = list()
	data["unclaimedPoints"] = stored_points

	data["materials"] = list()
	var/datum/component/material_container/mat_container = materials.mat_container
	if (mat_container)
		for(var/datum/material/material as anything in mat_container.materials)
			var/amount = mat_container.materials[material]
			var/sheet_amount = amount / MINERAL_MATERIAL_AMOUNT
			data["materials"] += list(list(
				"name" = material.name,
				"ref" = REF(material),
				"amount" = sheet_amount,
				"value" = ore_values[material.type],
			))

		data["alloys"] = list()
		for(var/design_path in stored_research.researched_designs)
			var/datum/design/alloy = SSresearch.techweb_designs[design_path]
			data["alloys"] += list(list(
				"name" = alloy.name,
				"path" = design_path,
				"amount" = can_smelt_alloy(alloy),
			))
	else
		data["alloys"] = null // In case we lose mat_container while UI is open somehow

	if (!mat_container)
		data["disconnected"] = "local mineral storage is unavailable"
	else if (!materials.silo)
		data["disconnected"] = "no ore silo connection is available; storing locally"
	else if (materials.on_hold())
		data["disconnected"] = "mineral withdrawal is on hold"
	else
		data["disconnected"] = null

	return data

/obj/machinery/mineral/ore_redemption/ui_act(action, params)
	if(..())
		return
	var/datum/component/material_container/mat_container = materials.mat_container
	switch(action)
		if("Claim")
			if(!stored_points)
				to_chat(usr, span_warning("No points to claim."))
				return

			var/mob/living/user = usr
			var/obj/item/card/id/user_id_card = user.get_idcard(TRUE)
			if(!user_id_card)
				to_chat(usr, span_warning("No ID detected."))
				return
			if(!user_id_card.registered_account)
				to_chat(usr, span_warning("No bank account detected on the ID card."))
				return

			user_id_card.registered_account.adjust_currency(ACCOUNT_CURRENCY_MINING, stored_points)
			stored_points = 0
			. = TRUE
		if("Release")
			if(!mat_container)
				return
			if(materials.silo && !materials.silo.can_user_access(usr))
				return TRUE

			if(materials.on_hold())
				to_chat(usr, span_warning("Mineral access is on hold, please contact the quartermaster."))
			else if(!allowed(usr)) //Check the ID inside, otherwise check the user
				to_chat(usr, span_warning("Required access not found."))
			else
				var/datum/material/mat = locate(params["ref"])

				var/amount = mat_container.materials[mat]
				if(!amount)
					return

				var/stored_amount = CEILING(amount / MINERAL_MATERIAL_AMOUNT, 0.1)

				if(!stored_amount)
					return

				var/desired = text2num(params["sheets"])
				var/sheets_to_remove = round(min(desired, 50, stored_amount))

				var/count = mat_container.retrieve_sheets(sheets_to_remove, mat, get_step(src, output_dir))
				var/list/mats = list()
				mats[mat] = MINERAL_MATERIAL_AMOUNT
				materials.silo_log(src, "released", -count, "sheets", mats, usr)
				//Logging deleted for quick coding
				. = TRUE
		if("Smelt")
			if(!mat_container)
				return
			if(materials.silo && !materials.silo.can_user_access(usr))
				return TRUE
			if(materials.on_hold())
				to_chat(usr, span_warning("Mineral access is on hold, please contact the quartermaster."))
				return
			var/alloy_path = text2path(params["path"])
			if(!stored_research.researched_designs[alloy_path])
				return
			var/datum/design/alloy = SSresearch.techweb_designs[alloy_path]

			var/mob/living/user = usr
			var/obj/item/card/id/user_id_card = user.get_idcard(TRUE)
			if((check_access(user_id_card) || allowed(usr)) && alloy)
				var/amount = round(min(text2num(params["sheets"]), 50, can_smelt_alloy(alloy)))
				if(amount < 1) //no negative mats
					return
				mat_container.use_materials(alloy.materials, amount)
				materials.silo_log(src, "released", -amount, "sheets", alloy.materials, usr)
				var/output
				if(ispath(alloy.build_path, /obj/item/stack/sheet))
					output = new alloy.build_path(src, amount)
				else
					output = new alloy.build_path(src)
				unload_mineral(output)
				. = TRUE
			else
				to_chat(usr, span_warning("Required access not found."))

/obj/machinery/mineral/ore_redemption/ex_act(severity, target)
	do_sparks(5, TRUE, src)
	..()

/obj/machinery/mineral/ore_redemption/update_icon()
	if(powered())
		icon_state = initial(icon_state)
	else
		icon_state = "[initial(icon_state)]-off"
	return
