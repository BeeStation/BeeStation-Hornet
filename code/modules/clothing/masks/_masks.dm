/obj/item/clothing/mask
	abstract_type = /obj/item/clothing/mask
	name = "mask"
	icon = 'icons/obj/clothing/masks.dmi'
	body_parts_covered = HEAD
	slot_flags = ITEM_SLOT_MASK
	strip_delay = 40
	equip_delay_other = 40
	custom_price = 25
	var/mask_adjusted = FALSE
	var/adjusted_flags = null
	var/modifies_speech = FALSE //don't change this at runtime or at the very least while it is being worn
	var/obj/item/organ/tongue/tongue_override = null //override say/yell/ask/etc verbs and speech spans using the selected tongue

/obj/item/clothing/mask/dropped(mob/user, silent)
	. = ..()
	if(tongue_override)
		clear_tongue_override(user)


/obj/item/clothing/mask/equipped(mob/user, slot)
	. = ..()
	if((slot & ITEM_SLOT_MASK) && modifies_speech)
		RegisterSignal(user, COMSIG_MOB_SAY, PROC_REF(modify_speech))
		if(tongue_override)
			set_tongue_override(user)
	else if(modifies_speech)
		UnregisterSignal(user, COMSIG_MOB_SAY)
		if(tongue_override)
			clear_tongue_override(user)

/obj/item/clothing/mask/dropped(mob/M)
	. = ..()
	UnregisterSignal(M, COMSIG_MOB_SAY)


/obj/item/clothing/mask/proc/modify_speech(datum/source, list/speech_args)
	SIGNAL_HANDLER

	//tongue override stuff
	if(!tongue_override || (clothing_flags & VOICEBOX_DISABLED))
		return
	var/mob/living/carbon/human/wearer = source
	var/obj/item/organ/tongue/user_tongue = wearer?.get_organ_slot(ORGAN_SLOT_TONGUE)
	if(!user_tongue)
		return
	if(user_tongue::added_speech_span)
		speech_args[SPEECH_SPANS] -= user_tongue.added_speech_span
	speech_args[SPEECH_SPANS] |= tongue_override::added_speech_span

/obj/item/clothing/mask/proc/set_tongue_override(user, obj/item/organ/tongue/tongue)
	if(tongue)
		tongue_override = tongue
	if(clothing_flags & VOICEBOX_DISABLED)
		return
	var/mob/living/carbon/human/wearer = user
	if(!wearer)
		return
	var/obj/item/organ/tongue/user_tongue = wearer.get_organ_slot(ORGAN_SLOT_TONGUE)
	if(!user_tongue)
		return

	user_tongue.temp_say_mod = tongue_override::say_mod
	user_tongue.temp_exclaim_mod = tongue_override::exclaim_mod
	user_tongue.temp_yell_mod = tongue_override::yell_mod
	user_tongue.temp_ask_mod = tongue_override::ask_mod

/obj/item/clothing/mask/proc/clear_tongue_override(user)

	var/mob/living/carbon/human/wearer = user
	if(!user)
		return
	var/obj/item/organ/tongue/user_tongue = wearer.get_organ_slot(ORGAN_SLOT_TONGUE)
	if(!user_tongue)
		return

	user_tongue.temp_say_mod = ""
	user_tongue.temp_exclaim_mod = ""
	user_tongue.temp_yell_mod = ""
	user_tongue.temp_ask_mod = ""

/obj/item/clothing/mask/attack_self(mob/user)
	if(!(clothing_flags & VOICEBOX_TOGGLABLE))
		return

	clothing_flags ^= (VOICEBOX_DISABLED)
	var/status = !(clothing_flags & VOICEBOX_DISABLED)
	to_chat(user, span_notice("You turn the voice box in [src] [status ? "on" : "off"]."))

/obj/item/clothing/mask/worn_overlays(mutable_appearance/standing, isinhands = FALSE, icon_file, item_layer, atom/origin)
	. = ..()
	if(isinhands)
		return

	if(body_parts_covered & HEAD)
		if(damaged_clothes)
			. += mutable_appearance('icons/effects/item_damage.dmi', "damagedmask", item_layer)
		var/blood_overlay = get_blood_overlay("maskblood", item_layer)
		if(blood_overlay)
			. += blood_overlay

/obj/item/clothing/mask/update_clothes_damaged_state(damaged_state = CLOTHING_DAMAGED)
	..()
	if(ismob(loc))
		var/mob/M = loc
		M.update_worn_mask()

//Proc that moves gas/breath masks out of the way, disabling them and allowing pill/food consumption
/obj/item/clothing/mask/proc/adjustmask(mob/living/carbon/user)
	if(user && user.incapacitated)
		return
	mask_adjusted = !mask_adjusted
	if(!mask_adjusted)
		icon_state = initial(icon_state)
		gas_transfer_coefficient = initial(gas_transfer_coefficient)
		clothing_flags |= visor_flags
		flags_inv |= visor_flags_inv
		flags_cover |= visor_flags_cover
		to_chat(user, span_notice("You push \the [src] back into place."))
		slot_flags = initial(slot_flags)
	else
		icon_state += "_up"
		to_chat(user, span_notice("You push \the [src] out of the way."))
		gas_transfer_coefficient = null
		clothing_flags &= ~visor_flags
		flags_inv &= ~visor_flags_inv
		flags_cover &= ~visor_flags_cover
		if(adjusted_flags)
			slot_flags = adjusted_flags
	if(!istype(user))
		return
	if(user.wear_mask == src)
		user.refresh_obscured()
		user.wear_mask_update(src, toggle_off = mask_adjusted)
	if(loc == user)
		// Update action button icon for adjusted mask, if someone is holding it.
		user.update_action_buttons_icon() //when mask is adjusted out, we update all buttons icon so the user's potential internal tank correctly shows as off.

/obj/item/clothing/mask/compile_monkey_icon()
	var/identity = "[type]_[icon_state]" //Allows using multiple icon states for piece of clothing
	//If the icon, for this type of item, is already made by something else, don't make it again
	if(GLOB.monkey_icon_cache[identity])
		monkey_icon = GLOB.monkey_icon_cache[identity]
		return

	//Start with two sides
	var/icon/main = icon('icons/mob/clothing/mask.dmi', icon_state) //This takes the icon and uses the worn version of the icon
	var/icon/sub = icon('icons/mob/clothing/mask.dmi', icon_state)

	//merge the sub side with the main, after masking off the middle pixel line
	var/icon/mask = new('icons/mob/monkey.dmi', "monkey_mask_right") //masking
	main.AddAlphaMask(mask)
	mask = new('icons/mob/monkey.dmi', "monkey_mask_left")
	sub.AddAlphaMask(mask)
	sub.Shift(EAST, 1)
	main.Blend(sub, ICON_OVERLAY)

	//Flip it facing west, due to a spriting quirk
	sub = icon('icons/mob/clothing/mask.dmi', icon_state, dir = EAST)
	main.Insert(sub, dir = EAST)
	sub.Flip(WEST)
	main.Insert(sub, dir = WEST)

	//Mix in GAG color
	if(greyscale_colors)
		main.Blend(greyscale_colors, ICON_MULTIPLY)

	//Finished
	monkey_icon = main
	GLOB.monkey_icon_cache[identity] = icon(monkey_icon)
