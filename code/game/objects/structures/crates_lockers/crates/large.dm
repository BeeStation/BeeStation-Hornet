/obj/structure/closet/crate/large
	name = "large crate"
	desc = "A hefty wooden crate. You'll need a crowbar to get it open."
	icon_state = "large_crate"
	material_drop = /obj/item/stack/sheet/wood
	material_drop_amount = 4
	delivery_icon = "deliverybox"
	anchorable = FALSE
	integrity_failure = 0 //Makes the crate break when integrity reaches 0, instead of opening and becoming an invisible sprite.
	open_sound = 'sound/machines/closet/wooden_closet_open.ogg'
	close_sound = 'sound/machines/closet/wooden_closet_close.ogg'
	open_sound_volume = 25
	close_sound_volume = 50
	door_anim_time = 0
	custom_price = 100

/obj/structure/closet/crate/large/add_context_self(datum/screentip_context/context, mob/user)
	context.add_left_click_tool_action("Pry open", TOOL_CROWBAR)

/obj/structure/closet/crate/large/attack_hand(mob/user, list/modifiers)
	add_fingerprint(user)
	if(manifest)
		tear_manifest(user)
	else
		to_chat(user, span_warning("You need a crowbar to pry this open!"))

/obj/structure/closet/crate/large/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(user.combat_mode)
		return NONE

	to_chat(user, span_warning("You need a crowbar to pry this open!"))
	// Just stop. Do nothing. Don't turn into an invisible sprite. Don't open like a locker.
	// The large crate has no non-attack interactions other than the crowbar, anyway.
	return ITEM_INTERACT_BLOCKING

/obj/structure/closet/crate/large/crowbar_act(mob/living/user, obj/item/tool)
	if(manifest)
		tear_manifest(user)

	user.visible_message(
		span_notice("[user] pries [src] open."),
		span_notice("You pry open [src]."),
		span_hear("You hear splitting wood."),
	)
	playsound(src, 'sound/weapons/slashmiss.ogg', 75, TRUE)

	dump_contents()
	deconstruct(TRUE)
	return ITEM_INTERACT_SUCCESS
