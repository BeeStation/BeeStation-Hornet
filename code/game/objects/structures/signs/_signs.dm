/obj/structure/sign
	icon = 'icons/obj/decals.dmi'
	anchored = TRUE
	opacity = FALSE
	density = FALSE
	layer = SIGN_LAYER
	max_integrity = 100
	armor_type = /datum/armor/structure_sign
	/// If TRUE, this sign can be unwrenched and modified with a pen
	var/buildable_sign = TRUE

/datum/armor/structure_sign
	melee = 50
	fire = 50
	acid = 50

/obj/structure/sign/basic
	name = "blank sign"
	desc = "How can signs be real if our eyes aren't real?"
	icon_state = "backing"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/basic, 32)

/obj/structure/sign/add_context_self(datum/screentip_context/context, mob/user)
	if(buildable_sign)
		context.add_left_click_tool_action("Detach", TOOL_WRENCH)
		context.add_left_click_item_action("Customize", /obj/item/pen)

/obj/structure/sign/play_attack_sound(damage_amount, damage_type = BRUTE, damage_flag = 0)
	switch(damage_type)
		if(BRUTE)
			if(damage_amount)
				playsound(src.loc, 'sound/weapons/slash.ogg', 80, TRUE)
			else
				playsound(loc, 'sound/weapons/tap.ogg', 50, TRUE)
		if(BURN)
			playsound(loc, 'sound/items/welder.ogg', 80, TRUE)

/obj/structure/sign/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!istype(tool, /obj/item/pen) || !buildable_sign)
		return NONE

	var/static/list/sign_types
	if(!sign_types)
		sign_types = list()
		for(var/obj/structure/sign/potential_sign as anything in subtypesof(/obj/structure/sign))
			// turns something like "\improper SECURE AREA" into "Secure Area"
			var/shown_name = full_capitalize(trim(LOWER_TEXT(format_text(potential_sign::name))))
			if(sign_types[shown_name])
				stack_trace("Two signs share the same sign_change_name: [sign_types[shown_name]] and [potential_sign]")
				continue
			sign_types[shown_name] = potential_sign
		sign_types = sort_list(sign_types) //Alphabetizes the results.

	var/obj/structure/sign/sign_type = sign_types[tgui_input_list(user, "Select a sign type.", "Sign Customization", sign_types)]
	//Make sure user is adjacent still
	if(!sign_type || !user.can_perform_action(src))
		return

	playsound(src, /datum/sound_effect/writing_pen, 50, TRUE, SHORT_RANGE_SOUND_EXTRARANGE, SOUND_FALLOFF_EXPONENT + 3, ignore_walls = FALSE)

	// It's import to clone the pixel layout information
	// Otherwise signs revert to being on the turf and  move jarringly
	var/obj/structure/sign/new_sign = new sign_type(get_turf(src))
	new_sign.dir = dir
	new_sign.pixel_x = pixel_x
	new_sign.pixel_y = pixel_y
	new_sign.pixel_w = pixel_w
	new_sign.pixel_z = pixel_z
	qdel(src)

/obj/structure/sign/wrench_act(mob/living/user, obj/item/tool)
	if(!buildable_sign)
		return NONE

	user.visible_message(
		span_notice("[user] starts removing [src]..."),
		span_notice("You start unfastening [src]."),
	)
	tool.play_tool_sound(src)
	if(!tool.use_tool(src, user, 4 SECONDS))
		return ITEM_INTERACT_BLOCKING

	playsound(src, 'sound/items/deconstruct.ogg', 50, TRUE)
	user.visible_message(
		span_notice("[user] unfastens [src]."),
		span_notice("You unfasten [src]."),
	)
	deconstruct(TRUE)
	return ITEM_INTERACT_SUCCESS

/obj/structure/sign/deconstruct(disassembled)
	if(!(flags_1 & NODECONSTRUCT_1))
		var/obj/item/sign_backing/backing = new(drop_location())
		backing.name = name
		backing.desc = "[desc] It can be placed on a wall."
		backing.icon = icon
		backing.icon_state = icon_state
		backing.sign_path = type
		backing.setDir(dir)
	return ..()

/obj/item/sign_backing
	name = "sign backing"
	desc = "A sign with adhesive backing."
	icon = 'icons/obj/decals.dmi'
	icon_state = "backing"
	w_class = WEIGHT_CLASS_NORMAL
	resistance_flags = FLAMMABLE

	/// The type of sign that will be created when placed on a turf
	var/sign_path = /obj/structure/sign/basic

/obj/item/sign_backing/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(!iswallturf(interacting_with))
		return NONE

	var/turf/target_turf = interacting_with
	var/turf/user_turf = get_turf(user)
	var/inbetween_dir = get_dir(user_turf, target_turf)
	if(!(inbetween_dir in GLOB.cardinals))
		balloon_alert(user, "stand in line with the wall!")
		return ITEM_INTERACT_BLOCKING

	var/obj/structure/sign/placed_sign = new sign_path(user_turf)
	switch(inbetween_dir)
		if(NORTH)
			placed_sign.pixel_y = 32
		if(SOUTH)
			placed_sign.pixel_y = -32
		if(EAST)
			placed_sign.pixel_x = 32
		if(WEST)
			placed_sign.pixel_x = -32

	user.visible_message(
		span_notice("[user] fastens [src] to [target_turf]."),
		span_notice("You attach the sign to [target_turf]."),
	)
	playsound(target_turf, 'sound/items/deconstruct.ogg', 50, TRUE)
	placed_sign.setDir(inbetween_dir)
	qdel(src)

/obj/structure/sign/nanotrasen
	name = "\improper Nanotrasen logo"
	desc = "A sign with the Nanotrasen logo on it. Glory to Nanotrasen!"
	icon_state = "nanotrasen"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/nanotrasen, 32)

/obj/structure/sign/logo
	name = "\improper Nanotrasen logo"
	desc = "The Nanotrasen corporate logo."
	icon_state = "nanotrasen_sign1"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/logo, 32)
