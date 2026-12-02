/obj/item/clothing/under
	abstract_type = /obj/item/clothing/under
	name = "under"
	icon = 'icons/obj/clothing/under/default.dmi'
	worn_icon = 'icons/mob/clothing/under/default.dmi'
	body_parts_covered = CHEST|GROIN|LEGS|ARMS
	slot_flags = ITEM_SLOT_ICLOTHING
	armor_type = /datum/armor/clothing_under
	supports_variations_flags = CLOTHING_DIGITIGRADE_MASK
	bodyshapes_with_variations = BODYSHAPE_DIGITIGRADE
	equip_sound = 'sound/items/equip/jumpsuit_equip.ogg'
	drop_sound = 'sound/items/handling/cloth/cloth_drop.ogg'
	pickup_sound =  'sound/items/handling/cloth/cloth_pickup.ogg'
	dying_key = DYE_REGISTRY_UNDER
	interaction_flags_click = ALLOW_RESTING

	/// Has this undersuit been freshly laundered and, as such, imparts a mood bonus for wearing
	var/freshly_laundered = FALSE

	// Alt style handling
	/// Can this suit be adjustd up or down to an alt style
	var/can_adjust = TRUE
	/// If adjusted what style are we currently using?
	var/adjusted = NORMAL_STYLE
	/// For adjusted/rolled-down jumpsuits. FALSE = exposes chest and arms, TRUE = exposes arms only
	var/alt_covers_chest = FALSE
	/// The variable containing the flags for how the woman uniform cropping is supposed to interact with the sprite.
	var/female_sprite_flags = FEMALE_UNIFORM_FULL

	// Sensor handling
	/// Does this undersuit have suit sensors in general
	var/has_sensor = HAS_SENSORS
	/// Does this undersuit spawn with a random sensor value
	var/random_sensor = TRUE
	/// What is the active sensor mode of this udnersuit
	var/sensor_mode = SENSOR_OFF

	/// Assoc list [key: slot]: /obj/item/clothing/accessory
	var/list/attached_accessories = list()
	var/mutable_appearance/accessory_overlay_under
	var/mutable_appearance/accessory_overlay_over

	/// Reference to our billing component, so we can shut down
	var/datum/component/bill_agent/scheduled/suit_sensors/bill_agent_sensors

/datum/armor/clothing_under
	bio = 10
	bleed = 10

/obj/item/clothing/under/Initialize(mapload)
	. = ..()
	if(random_sensor)
		//make the sensor mode favor higher levels, except coords.
		set_sensor_mode(pick(SENSOR_VITALS, SENSOR_VITALS, SENSOR_VITALS, SENSOR_LIVING, SENSOR_LIVING, SENSOR_COORDS, SENSOR_COORDS, SENSOR_OFF))
	//ensure we add or remove relevant clothing traits based on base sensor status and mode
	update_wearer_status()
	// Billing
	var/turf/T = get_turf(src)
	if(T && is_station_level(T.z))
		bill_agent_sensors = AddComponent(/datum/component/bill_agent/scheduled/suit_sensors, ACCOUNT_MED_ID, TRUE, BILL_TAG_SENSORS)

/obj/item/clothing/under/worn_overlays(mutable_appearance/standing, isinhands = FALSE, icon_file, item_layer, atom/origin)
	. = ..()
	if(isinhands)
		return

	if(damaged_clothes)
		. += mutable_appearance('icons/effects/item_damage.dmi', "damageduniform", item_layer +  0.0002)
	if(GET_ATOM_BLOOD_DNA_LENGTH(src))
		var/mutable_appearance/bloody_uniform = mutable_appearance('icons/effects/blood.dmi', "uniformblood", item_layer + 0.0002)
		bloody_uniform.color = get_blood_dna_color(GET_ATOM_BLOOD_DNA(src))
		. += bloody_uniform
	if(accessory_overlay_under)
		accessory_overlay_under.layer = item_layer +  0.0001
		. += accessory_overlay_under

/obj/item/clothing/under/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(has_sensor == BROKEN_SENSORS && istype(tool, /obj/item/stack/cable_coil))
		var/obj/item/stack/cable_coil/cable = tool
		cable.use(1)
		set_has_sensor(HAS_SENSORS)
		to_chat(user, span_notice("You repair the suit sensors on [src] with [cable]."))
		return ITEM_INTERACT_SUCCESS
	if(istype(tool, /obj/item/clothing/accessory))
		return attach_accessory(tool, user)
	return ..()

/obj/item/clothing/under/attack_hand_secondary(mob/user, list/modifiers)
	. = ..()
	if(. == SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN)
		return

	toggle()
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/item/clothing/under/update_clothes_damaged_state(damaged_state = CLOTHING_DAMAGED)
	. = ..()
	if(ismob(loc))
		var/mob/M = loc
		M.update_worn_undersuit()
	if(damaged_state == CLOTHING_SHREDDED && has_sensor > NO_SENSORS)
		set_has_sensor(BROKEN_SENSORS)
	else if(damaged_state == CLOTHING_PRISTINE && has_sensor == BROKEN_SENSORS)
		set_has_sensor(HAS_SENSORS)
	set_sensor_mode(NO_SENSORS)

/obj/item/clothing/under/add_context_self(datum/screentip_context/context, mob/user)
	if(isnull(context.held_item) && has_sensor == HAS_SENSORS)
		context.add_right_click_action("Toggle suit sensors")

	if(istype(context.held_item, /obj/item/clothing/accessory))
		var/obj/item/clothing/accessory/accessory = context.held_item
		if(accessory.can_attach_accessory(src, user, TRUE))
			context.add_left_click_action("Attach accessory")

	if(has_sensor == BROKEN_SENSORS)
		context.add_left_click_item_action("Repair suit sensors", /obj/item/stack/cable_coil)

	if(length(attached_accessories))
		context.add_alt_click_item_action("Remove accessory", null)
	else if(can_adjust)
		context.add_alt_click_action(adjusted == ALT_STYLE ? "Wear normally" : "Wear casually")

/obj/item/clothing/under/emp_act()
	. = ..()
	if(. & EMP_PROTECT_SELF)
		return
	if(has_sensor == NO_SENSORS || has_sensor == BROKEN_SENSORS)
		return

	set_sensor_mode(pick(SENSOR_OFF, SENSOR_OFF, SENSOR_OFF, SENSOR_LIVING, SENSOR_LIVING, SENSOR_VITALS, SENSOR_VITALS, SENSOR_COORDS))
	playsound(src, 'sound/effects/sparks/sparks3.ogg', 75, TRUE, extrarange = SHORT_RANGE_SOUND_EXTRARANGE, ignore_walls = FALSE)
	visible_message(span_warning("The [src]'s medical sensors flash and change rapidly!"), blind_message = span_warning("The [src] makes an electronic sizzling sound!"), vision_distance = COMBAT_MESSAGE_RANGE)

/obj/item/clothing/under/visual_equipped(mob/user, slot)
	..()
	if(adjusted)
		adjusted = NORMAL_STYLE
		female_sprite_flags = initial(female_sprite_flags)
		if(!alt_covers_chest)
			body_parts_covered |= CHEST

	if(ishuman(user) || ismonkey(user))
		var/mob/living/carbon/human/H = user
		H.update_worn_undersuit()
	if(slot == ITEM_SLOT_ICLOTHING)
		set_sensor_mode(sensor_mode, TRUE)

	if(length(attached_accessories) && slot != ITEM_SLOT_HANDS && ishuman(user))
		var/mob/living/carbon/human/H = user
		// Check for oversuit update
		for (var/acc_slot in attached_accessories)
			var/obj/item/clothing/accessory/accessory = attached_accessories[acc_slot]
			if (accessory.above_suit)
				H.update_worn_oversuit()
				break

/obj/item/clothing/under/update_overlays()
	. = ..()
	var/list/accessories = list()
	for (var/accessory_slot in attached_accessories)
		var/obj/item/clothing/accessory/accessory = attached_accessories[accessory_slot]
		BINARY_INSERT(accessory, accessories, /obj/item/clothing/accessory, accessory, accessory_layer, COMPARE_KEY)
	var/current_pixel_y = 0
	for (var/obj/item/clothing/accessory/accessory in accessories)
		if (!accessory.icon_state)
			continue
		// Copy the appearance
		var/mutable_appearance/accessory_appearance = mutable_appearance()
		accessory_appearance.appearance = accessory.appearance
		if (accessory.minimize_when_attached)
			accessory_appearance.transform *= 0.5
			accessory_appearance.pixel_x += 8
			accessory_appearance.pixel_y -= 8 - 8 * current_pixel_y
			current_pixel_y ++
		. += accessory_appearance

/obj/item/clothing/under/generate_digitigrade_icons(icon/base_icon, greyscale_colors)
	var/icon/legs = icon(SSgreyscale.GetColoredIconByType(/datum/greyscale_config/digitigrade, greyscale_colors), "jumpsuit_worn")
	return replace_icon_legs(base_icon, legs)

/obj/item/clothing/under/equipped(mob/user, slot)
	. = ..()
	if (slot & slot_flags)
		if(freshly_laundered)
			freshly_laundered = FALSE
			SEND_SIGNAL(user, COMSIG_ADD_MOOD_EVENT, "fresh_laundry", /datum/mood_event/fresh_laundry)
		for (var/acc_slot in attached_accessories)
			var/obj/item/clothing/accessory/accessory = attached_accessories[acc_slot]
			accessory.on_uniform_equip(src, user)
		update_wearer_status()
		// Billing
		// TODO: This feels a little dumb. Fix for outfits that get made in the void then worn - Racc
		var/turf/T = get_turf(src)
		if(!bill_agent_sensors && T && is_station_level(T.z))
			bill_agent_sensors = AddComponent(/datum/component/bill_agent/scheduled/suit_sensors, ACCOUNT_MED_ID, TRUE, BILL_TAG_SENSORS)
		bill_agent_sensors?.toggle_disabled(FALSE)

/obj/item/clothing/under/dropped(mob/user)
	. = ..()
	bill_agent_sensors?.toggle_disabled(TRUE)

/obj/item/clothing/under/proc/set_sensors(mob/user)
	if(user.stat != CONSCIOUS)
		return
	if(!can_use(user))
		return
	if(has_sensor == LOCKED_SENSORS)
		to_chat(user, span_warning("The controls are locked."))
		return FALSE
	if(has_sensor == BROKEN_SENSORS)
		to_chat(user, span_warning("The sensors have shorted out!"))
		return FALSE
	if(src.has_sensor <= NO_SENSORS)
		to_chat(user, span_warning("This suit does not have any sensors."))
		return FALSE
	// Billing lockout
	if(bill_agent_sensors && !bill_agent_sensors.check_forgiveness())
		to_chat(user, span_warning("Too many outstanding invoices, disabling sensors..."))
		set_sensor_mode(SENSOR_OFF)
		log_combat(user, src.loc, "changed sensors to [SENSOR_OFF] due to a billing interaction")
		return FALSE

	var/list/modes = list("Off", "Binary vitals", "Exact vitals", "Tracking beacon")
	var/switchMode = tgui_input_list(user, "Select a sensor mode", "Suit Sensors", modes, modes[sensor_mode + 1])
	if(isnull(switchMode))
		return
	if(get_dist(user, src) > 1)
		to_chat(user, span_warning("You have moved too far away!"))
		return

	var/sensor_selection = modes.Find(switchMode) - 1
	if (src.loc == user)
		switch(sensor_selection)
			if(NO_SENSORS)
				to_chat(user, span_notice("You disable your suit's remote sensing equipment."))
			if(SENSOR_LIVING)
				to_chat(user, span_notice("Your suit will now only report whether you are alive or dead."))
			if(SENSOR_VITALS)
				to_chat(user, span_notice("Your suit will now only report your exact vital lifesigns."))
			if(SENSOR_COORDS)
				to_chat(user, span_notice("Your suit will now report your exact vital lifesigns as well as your coordinate position."))
		set_sensor_mode(sensor_selection)
	else if(istype(src.loc, /mob))
		var/mob/living/carbon/human/wearer = src.loc
		wearer.visible_message(span_notice("[user] tries to set [wearer]'s sensors."), \
						span_warning("[user] is trying to set your sensors."), null, COMBAT_MESSAGE_RANGE)
		if(do_after(user, 1.5 SECONDS, wearer))
			switch(sensor_selection)
				if(NO_SENSORS)
					wearer.visible_message(span_warning("[user] disables [wearer]'s remote sensing equipment."), \
						span_warning("[user] disables your remote sensing equipment."), null, COMBAT_MESSAGE_RANGE)
				if(SENSOR_LIVING)
					wearer.visible_message(span_notice("[user] turns [wearer]'s remote sensors to binary."), \
						span_notice("[user] turns your remote sensors to binary."), null, COMBAT_MESSAGE_RANGE)
				if(SENSOR_VITALS)
					wearer.visible_message(span_notice("[user] turns [wearer]'s remote sensors to track vitals."), \
						span_notice("[user] turns your remote sensors to track vitals."), null, COMBAT_MESSAGE_RANGE)
				if(SENSOR_COORDS)
					wearer.visible_message(span_notice("[user] turns [wearer]'s remote sensors to maximum."), \
						span_notice("[user] turns your remote sensors to maximum."), null, COMBAT_MESSAGE_RANGE)
			set_sensor_mode(sensor_selection)
			log_combat(user, wearer, "changed sensors to [switchMode]")

/obj/item/clothing/under/proc/attach_accessory(obj/item/attaching_item, mob/user, notify_attach = TRUE)
	if(!istype(attaching_item, /obj/item/clothing/accessory))
		return NONE

	var/obj/item/clothing/accessory/attached_accessory = attaching_item
	if(!attached_accessory.can_attach_accessory(src, user, FALSE)) //Make sure the suit has a place to put the accessory.
		return ITEM_INTERACT_BLOCKING
	if(user && !user.temporarilyRemoveItemFromInventory(attached_accessory))
		return ITEM_INTERACT_BLOCKING
	if(!attached_accessory.attach(src, user))
		return ITEM_INTERACT_BLOCKING

	if(user && notify_attach)
		to_chat(user, span_notice("You attach [attached_accessory] to [src]."))

	update_accessory_overlays()
	return ITEM_INTERACT_SUCCESS

/obj/item/clothing/under/proc/update_accessory_overlays()
	if (accessory_overlay_over)
		accessory_overlay_over.overlays.Cut()
	if (accessory_overlay_under)
		accessory_overlay_under.overlays.Cut()
	// Populate overlays
	for (var/accessory_slot in attached_accessories)
		var/obj/item/clothing/accessory/accessory = attached_accessories[accessory_slot]
		var/accessory_icon = accessory.icon_state
		if (!accessory_icon)
			continue
		var/mutable_appearance/accessory_overlay = mutable_appearance('icons/mob/accessories.dmi', "[accessory_icon]")
		accessory_overlay.alpha = accessory.alpha
		accessory_overlay.color = accessory.color
		accessory_overlay.layer = FLOAT_PLANE + accessory.accessory_layer
		if (accessory.above_suit)
			if (!accessory_overlay_over)
				accessory_overlay_over = mutable_appearance()
				accessory_overlay_over.appearance_flags |= RESET_COLOR
			accessory_overlay_over.overlays += accessory_overlay
		else
			if (!accessory_overlay_under)
				accessory_overlay_under = mutable_appearance()
				accessory_overlay_under.appearance_flags |= RESET_COLOR
			accessory_overlay_under.overlays += accessory_overlay
	if (accessory_overlay_over && !length(accessory_overlay_over.overlays))
		accessory_overlay_over = null
	if (accessory_overlay_under && !length(accessory_overlay_under.overlays))
		accessory_overlay_under = null
	// Update if necessary
	if (ishuman(loc))
		var/mob/living/carbon/human/H = loc
		H.update_worn_undersuit()
		H.update_worn_oversuit()
	if(ismonkey(loc))
		var/mob/living/carbon/monkey/H = loc
		H.update_worn_undersuit()

/obj/item/clothing/under/proc/remove_accessory(mob/user)
	if(!isliving(user))
		return
	if(!can_use(user))
		return

	var/obj/item/clothing/accessory/attached_accessory = attached_accessories[attached_accessories[1]]

	if (length(attached_accessories) > 1)
		var/list/options = list()
		for (var/accessory_slot in attached_accessories)
			var/obj/item/clothing/accessory/accessory = attached_accessories[accessory_slot]
			options[accessory.name] = accessory
		var/result = tgui_input_list(user, "Which accessory would you like to remove?", "Remove Accessory", options)
		if (!result)
			return
		if(!isliving(user))
			return
		if(!can_use(user))
			return
		attached_accessory = options[result]
	if (!attached_accessory)
		return

	attached_accessory.detach(src, user)
	if(user.put_in_hands(attached_accessory))
		to_chat(user, span_notice("You detach [attached_accessory] from [src]."))
	else
		to_chat(user, span_notice("You detach [attached_accessory] from [src] and it falls on the floor."))

/// Changes whether the suit sensor has a sensor, or if it's broken, etc. and handles updating mob status if applicable
/obj/item/clothing/under/proc/set_has_sensor(new_has_sensor)
	if(new_has_sensor == has_sensor)
		return FALSE
	if(new_has_sensor < BROKEN_SENSORS || new_has_sensor > LOCKED_SENSORS)
		stack_trace("Invalid has_sensor value [new_has_sensor] passed to set_has_sensor()")
		return FALSE
	has_sensor = new_has_sensor
	update_wearer_status()
	return TRUE

/// Changes the active sensor mode of the suit and handles updating mob status if applicable
/obj/item/clothing/under/proc/set_sensor_mode(new_sensor_mode)
	if(new_sensor_mode == sensor_mode)
		return FALSE
	if(new_sensor_mode < SENSOR_OFF || new_sensor_mode > SENSOR_COORDS)
		stack_trace("Invalid sensor_mode value [new_sensor_mode] passed to set_sensor_mode()")
		return FALSE
	sensor_mode = new_sensor_mode
	update_wearer_status()

/obj/item/clothing/under/proc/update_wearer_status()
	// handle if we show up at all on suit sensors
	if(has_sensor <= NO_SENSORS || sensor_mode <= SENSOR_OFF)
		detach_clothing_traits(TRAIT_TRACKED_SENSORS)
	else
		attach_clothing_traits(TRAIT_TRACKED_SENSORS)
	// handle if the basic health hud pops up on us (on and vitals/coords tracking enabled)
	if(has_sensor <= NO_SENSORS || sensor_mode <= SENSOR_VITALS)
		detach_clothing_traits(TRAIT_BASIC_HEALTH_HUD_VISIBLE)
	else
		attach_clothing_traits(TRAIT_BASIC_HEALTH_HUD_VISIBLE)

	if(!ishuman(loc) || ishumantesting(loc))
		return

	var/mob/living/carbon/human/wearer = loc
	if(wearer.get_item_by_slot(ITEM_SLOT_ICLOTHING) != src)
		return

/obj/item/clothing/under/examine(mob/user)
	. = ..()
	if(freshly_laundered)
		. += "It looks fresh and clean."
	if(can_adjust)
		. += "Alt-click on [src] to wear it [adjusted == ALT_STYLE ? "normally" : "casually"]."
	if (has_sensor == BROKEN_SENSORS)
		. += "Its sensors appear to be shorted out."
	else if(has_sensor > NO_SENSORS)
		switch(sensor_mode)
			if(SENSOR_OFF)
				. += "Its sensors appear to be disabled."
			if(SENSOR_LIVING)
				. += "Its binary life sensors appear to be enabled."
			if(SENSOR_VITALS)
				. += "Its vital tracker appears to be enabled."
			if(SENSOR_COORDS)
				. += "Its vital tracker and tracking beacon appear to be enabled."
	var/mob/living/carbon/human/wearer = istype(loc, /mob/living/carbon/human) ? loc : null
	for (var/accessory_slot in attached_accessories)
		var/obj/item/clothing/accessory/accessory = attached_accessories[accessory_slot]
		// Hidden accessories do not show, unless the examiner is the person wearing it
		if (wearer != user && accessory.hidden)
			continue
		// Accessories that are below a suit hiding them do not show
		if (wearer != user && !accessory.above_suit && wearer && wearer.wear_suit && (wearer.wear_suit.body_parts_covered & accessory.attachment_slot))
			continue
		. += "It has \A [accessory] is attached to it's [LOWER_TEXT(accessory_slot)]."

/obj/item/clothing/under/verb/toggle()
	set name = "Adjust Suit Sensors"
	set category = "Object"
	set_sensors(usr)

/obj/item/clothing/under/attack_hand(mob/user, list/modifiers)
	for (var/accessory_slot in attached_accessories)
		var/obj/item/clothing/accessory/attached_accessory = attached_accessories[accessory_slot]
		if(attached_accessory && ispath(attached_accessory.atom_storage) && loc == user)
			attached_accessory.attack_hand(user)
			return
	return ..()

/obj/item/clothing/under/click_alt(mob/user)
	if(length(attached_accessories))
		remove_accessory(user)
		return CLICK_ACTION_SUCCESS
	else
		rolldown()
		return CLICK_ACTION_SUCCESS

/obj/item/clothing/under/verb/jumpsuit_adjust()
	set name = "Adjust Jumpsuit Style"
	set category = null
	set src in usr
	rolldown()

/obj/item/clothing/under/proc/rolldown()
	if(!can_use(usr))
		return
	if(!can_adjust)
		to_chat(usr, span_warning("You cannot wear this suit any differently!"))
		return
	if(toggle_jumpsuit_adjust())
		to_chat(usr, span_notice("You adjust the suit to wear it more casually."))
	else
		to_chat(usr, span_notice("You adjust the suit back to normal."))
	if(ishuman(usr))
		var/mob/living/carbon/human/H = usr
		H.update_worn_undersuit()
		H.update_body()

/obj/item/clothing/under/proc/toggle_jumpsuit_adjust()
	if(adjusted == DIGITIGRADE_STYLE)
		return
	adjusted = !adjusted
	if(adjusted)
		envirosealed = FALSE
		if(female_sprite_flags != FEMALE_UNIFORM_TOP_ONLY)
			female_sprite_flags = NO_FEMALE_UNIFORM
		if(!alt_covers_chest) // for the special snowflake suits that expose the chest when adjusted
			body_parts_covered &= ~CHEST
			body_parts_covered &= ~ARMS
	else
		female_sprite_flags = initial(female_sprite_flags)
		envirosealed = initial(envirosealed)
		if(!alt_covers_chest)
			body_parts_covered |= CHEST
			body_parts_covered |= ARMS
			if(!LAZYLEN(damage_by_parts))
				return adjusted
			for(var/zone in list(BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM)) // ugly check to make sure we don't reenable protection on a disabled part
				if(damage_by_parts[zone] > limb_integrity)
					body_parts_covered &= body_zone2cover_flags(zone)
	return adjusted

/obj/item/clothing/under/rank
	abstract_type = /obj/item/clothing/under/rank
	dying_key = DYE_REGISTRY_UNDER

/obj/item/clothing/under/compile_monkey_icon()
	var/identity = "[type]_[icon_state]" //Allows using multiple icon states for piece of clothing
	//If the icon, for this type of clothing, is already made by something else, don't make it again
	if(GLOB.monkey_icon_cache[identity])
		monkey_icon = GLOB.monkey_icon_cache[identity]
		return

	//Start with a base and align it with the mask
	var/icon/base = icon('icons/mob/clothing/under/default.dmi', icon_state, SOUTH) //This takes the icon and uses the worn version of the icon
	var/icon/back = icon('icons/mob/clothing/under/default.dmi', icon_state, NORTH) //Awkard but, we have to manually insert the back
	back.Shift(SOUTH, 2) //Allign with masks
	base.Shift(SOUTH, 2)

	//Break the base down into two parts and lay it on-top of the original. This helps with clothing being too small for monkeys
	var/icon/left = new(base)
	var/icon/mask = new('icons/mob/monkey.dmi', "monkey_mask_left")
	left.AddAlphaMask(mask)

	var/icon/right = new(base)
	mask = new('icons/mob/monkey.dmi', "monkey_mask_right")
	right.AddAlphaMask(mask)
	right.Shift(EAST, 1)

	var/icon/middle = new(base) //This part is used to correct a line of pixels
	mask = new('icons/mob/monkey.dmi', "monkey_mask_middle")
	middle.AddAlphaMask(mask)
	middle.Shift(EAST, 1)

	left.Blend(right, ICON_OVERLAY)
	left.Blend(middle, ICON_OVERLAY)
	base.Blend(left, ICON_OVERLAY)

	//Again for the back
	left = new(back)
	mask = new('icons/mob/monkey.dmi', "monkey_mask_left")
	left.AddAlphaMask(mask)

	right = new(back)
	right.Shift(EAST, 1)
	mask = new('icons/mob/monkey.dmi', "monkey_mask_right")
	right.AddAlphaMask(mask)

	left.Blend(right, ICON_OVERLAY)
	back.Blend(left, ICON_OVERLAY) //blend the outcome into the current to avoid a bald stripe

	//Now modify the left & right facing icons to better emphasize direction / volume
	left = new(base)
	left.Shift(WEST, 3)
	base.Insert(left, dir = WEST)

	right = new(left)
	right.Flip(EAST)
	base.Insert(right, dir = EAST)

	//Apply masking
	mask = new('icons/mob/monkey.dmi', "monkey_mask_cloth")//Roughly monkey shaped clothing
	base.AddAlphaMask(mask)
	back.AddAlphaMask(mask)
	base.Insert(back, dir = NORTH)//Insert faces into the base

	//Mix in GAG color
	if(greyscale_colors)
		base.Blend(greyscale_colors, ICON_MULTIPLY)

	//Finished!
	monkey_icon = base
	GLOB.monkey_icon_cache[identity] = icon(monkey_icon) //Don't create a reference to monkey icon

/obj/item/clothing/under/on_start_stripping(mob/source, mob/user, item_slot)
	if(!iscarbon(user))
		return FALSE

	var/mob/living/carbon/source_pocket = source
	var/obj/item/pocket_item = source_pocket.get_item_by_slot(ITEM_SLOT_LPOCKET)

	if(pocket_item && pocket_item.on_start_stripping(source, user, ITEM_SLOT_ICLOTHING))
		return TRUE

	pocket_item = source_pocket.get_item_by_slot(ITEM_SLOT_RPOCKET)
	if(pocket_item && pocket_item.on_start_stripping(source, user, ITEM_SLOT_ICLOTHING))
		return TRUE

	return FALSE

/obj/item/clothing/under/examine_worn_title(mob/living/wearer, mob/user, skip_examine_link = FALSE)
	var/mob/living/carbon/human/human_wearer = istype(wearer, /mob/living/carbon/human) ? wearer : null
	//accessory
	var/accessory_message = ""
	var/list/accessories = list()
	for (var/accessory_slot in attached_accessories)
		var/obj/item/clothing/accessory/accessory = attached_accessories[accessory_slot]
		// Hidden accessories do not show, unless the examiner is the person wearing it
		if (accessory.hidden && wearer != user)
			continue
		// Accessories that are below a suit hiding them do not show
		if (wearer != user && !accessory.above_suit && human_wearer && human_wearer.wear_suit && (human_wearer.wear_suit.body_parts_covered & accessory.attachment_slot))
			continue
		accessories += accessory.examine_worn_title(wearer, user)
	if (length(accessories))
		accessory_message += " with [english_list(accessories)]"
	return "[..()][accessory_message]"
