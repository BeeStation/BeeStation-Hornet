/obj/structure/closet/secure_closet/personal
	name = "personal closet"
	desc = "It's a secure locker for personnel. The first card swiped gains control."
	var/registered_name = null

/obj/structure/closet/secure_closet/personal/PopulateContents()
	if(prob(50))
		new /obj/item/storage/backpack/duffelbag(src)
	if(prob(50))
		new /obj/item/storage/backpack(src)
	else
		new /obj/item/storage/backpack/satchel(src)
	new /obj/item/radio/headset(src)

/obj/structure/closet/secure_closet/personal/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(user.combat_mode || (user in src))
		return NONE

	var/obj/item/card/id/id_card = tool.GetID()
	if(!istype(id_card) || !id_card.electric || opened)
		return ..()

	if(broken)
		broken_effect(user)
		return ITEM_INTERACT_BLOCKING

	if(id_card.registered_name == registered_name)
		if(togglelock(user, FALSE))
			return ITEM_INTERACT_SUCCESS
		return ITEM_INTERACT_BLOCKING

	var/list/card_access = id_card.GetAccess()
	if(((ACCESS_CAPTAIN in card_access) || (ACCESS_ALL_PERSONAL_LOCKERS in card_access)) && registered_name)
		registered_name = null
		balloon_alert_to_viewers("<font color='#ec8907'>Warning!</font> ID registry <font color='#ad3098'>purged!</font>", show_in_chat = FALSE)
		to_chat(user, span_notice("Locker ID registry purged."))
		playsound(src, 'sound/machines/uplinkerror.ogg', 50, FALSE)
		return ITEM_INTERACT_SUCCESS
	if(!id_card.registered_name)
		balloon_alert_to_viewers("<font color='#ec0707'>Error!</font> ID lacks name to register!", show_in_chat = FALSE)
		to_chat(user, span_warning("The ID lacks a name to register."))
		playsound(src, 'sound/machines/uplinkerror.ogg', 50, FALSE)
		return ITEM_INTERACT_BLOCKING

	if(!registered_name)
		registered_name = id_card.registered_name
		desc = "Owned by [registered_name]."
		playsound(src, 'sound/machines/terminal/terminal_success.ogg', 50)
		balloon_alert_to_viewers("ID registered! Welcome <font color='#ffea2d'>[registered_name]</font>!", show_in_chat = FALSE)
		to_chat(user, span_notice("Locker registered under the name of <b>[registered_name]</b>."))
		return ITEM_INTERACT_SUCCESS

	playsound(src, 'sound/machines/terminal/terminal_error.ogg', 50, FALSE)
	balloon_alert_to_viewers("<font color='#ec0707'>Access denied!</font>", show_in_chat = FALSE)
	to_chat(user, span_warning("Access denied!"))
	return ITEM_INTERACT_BLOCKING

/obj/structure/closet/secure_closet/personal/allowed(mob/user)
	if(issilicon(user) || IsAdminGhost(user))
		return TRUE
	if(!registered_name)
		return ..()
	if(!isliving(user))
		return FALSE
	var/mob/living/living_user = user
	var/obj/item/card/id/I = living_user.get_idcard()
	if(!I)
		return FALSE
	if(I.registered_name == registered_name)
		return TRUE
	return FALSE

/obj/structure/closet/secure_closet/personal/togglelock(mob/living/user, finger)
	if(broken)
		broken_effect(user)
		return FALSE
	if(!allowed(user))
		playsound(src, 'sound/machines/terminal/terminal_error.ogg', 50, FALSE)
		balloon_alert_to_viewers("<font color='#ec0707'>Access denied!</font>", show_in_chat = FALSE)
		to_chat(user, span_warning("Access denied!"))
		return FALSE

	if(finger)
		add_fingerprint(user)

	locked = !locked
	play_closet_lock_sound()
	if(locked)
		balloon_alert_to_viewers("Storage <font color='#eb0c0c'>Locked!</font>", show_in_chat = FALSE)
		to_chat(user, span_notice("You unlock [src]."))
	else
		balloon_alert_to_viewers("Storage <font color='#70eb0c'>Unlocked!</font>", show_in_chat = FALSE)
		to_chat(user, span_notice("You lock [src]."))
	update_appearance()
	return TRUE

/obj/structure/closet/secure_closet/personal/proc/broken_effect(mob/living/user)
	balloon_alert_to_viewers("<font color='#ec0707'>ERROR</font> LO/K MAL<font color='#22973c'>%$TI0</font>N!", show_in_chat = FALSE)
	to_chat(user, span_danger("It appears to be broken."))
	playsound(src, /datum/sound_effect/sparks, 50, TRUE)
	new /obj/effect/particle_effect/sparks(src)

/obj/structure/closet/secure_closet/personal/empty

/obj/structure/closet/secure_closet/personal/empty/PopulateContents()
	return

/obj/structure/closet/secure_closet/personal/patient
	name = "patient's closet"

/obj/structure/closet/secure_closet/personal/patient/PopulateContents()
	new /obj/item/clothing/under/color/white(src)
	new /obj/item/clothing/shoes/sneakers/white(src)

/obj/structure/closet/secure_closet/personal/cabinet
	icon_state = "cabinet"
	resistance_flags = FLAMMABLE
	max_integrity = 70
	door_anim_time = 0 // no animation
	open_sound = 'sound/machines/closet/wooden_closet_open.ogg'
	close_sound = 'sound/machines/closet/wooden_closet_close.ogg'
	lock_sound = 'sound/machines/terminal/terminal_select.ogg'
	unlock_sound = 'sound/machines/terminal/terminal_select.ogg'
	open_sound_volume = 25
	close_sound_volume = 50
	locking_volume = 25

/obj/structure/closet/secure_closet/personal/cabinet/PopulateContents()
	new /obj/item/storage/backpack/satchel/leather/withwallet(src)
	new /obj/item/instrument/piano_synth(src)
	new /obj/item/radio/headset(src)
