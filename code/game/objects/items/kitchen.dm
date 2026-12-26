/* Kitchen tools
 * Contains:
 *		Fork
 *		Spoon
 *		Ladle
 *		Kitchen knives
 *		Ritual Knife
 *		Butcher's cleaver
 *		Combat Knife
 *		Rolling Pins
 *      Poison Knife
 */

/obj/item/kitchen
	abstract_type = /obj/item/kitchen
	icon = 'icons/obj/service/kitchen.dmi'
	lefthand_file = 'icons/mob/inhands/equipment/kitchen_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/kitchen_righthand.dmi'
	item_flags = ISWEAPON

/obj/item/kitchen/fork
	name = "fork"
	desc = "Pointy."
	icon_state = "fork"
	force = 5
	w_class = WEIGHT_CLASS_TINY
	throwforce = 0
	throw_speed = 3
	throw_range = 5
	custom_price = 5 /// Silly useless thing
	custom_materials = list(/datum/material/iron=80)
	obj_flags = CONDUCTS_ELECTRICITY
	attack_verb_continuous = list("attacks", "stabs", "pokes")
	attack_verb_simple = list("attack", "stab", "poke")
	hitsound = 'sound/weapons/bladeslice.ogg'
	armor_type = /datum/armor/kitchen_fork
	pickup_sound = /datum/sound_effect/cutlery_pickup
	drop_sound = /datum/sound_effect/cutlery_drop

/datum/armor/kitchen_fork
	fire = 50
	acid = 30

/obj/item/kitchen/fork/suicide_act(mob/living/carbon/user)
	user.visible_message(span_suicide("[user] stabs \the [src] into [user.p_their()] chest! It looks like [user.p_theyre()] trying to take a bite out of [user.p_them()]self!"))
	playsound(src, 'sound/items/eatfood.ogg', 50, 1)
	return BRUTELOSS

/obj/item/kitchen/fork/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/utensil, "forkloaded", "forkful", 'sound/items/eatfood.ogg')

/obj/item/kitchen/fork/attack(mob/living/carbon/M, mob/living/carbon/user)
	if(!istype(M))
		return ..()

	if(user.is_zone_selected(BODY_ZONE_PRECISE_EYES, precise_only = TRUE) && user.is_zone_selected(BODY_GROUP_CHEST_HEAD))
		if(HAS_TRAIT(user, TRAIT_CLUMSY) && prob(50))
			M = user
		if (eyestab(M, user, src, silent = user.is_zone_selected(BODY_GROUP_CHEST_HEAD)))
			return TRUE
	return ..()

/obj/item/kitchen/spoon
	name = "spoon"
	desc = "Just be careful your food doesn't melt the spoon first."
	icon_state = "spoon"
	base_icon_state = "spoon"
	pickup_sound = /datum/sound_effect/cutlery_pickup
	drop_sound = /datum/sound_effect/cutlery_drop
	w_class = WEIGHT_CLASS_TINY
	obj_flags = CONDUCTS_ELECTRICITY
	force = 5
	throwforce = 0
	attack_verb_simple = list("whack", "spoon", "tap")
	attack_verb_continuous = list("whacks", "spoons", "taps")
	armor_type = /datum/armor/kitchen_spoon
	custom_materials = list(/datum/material/iron=80)
	custom_price = 5
	tool_behaviour = TOOL_MINING
	toolspeed = 25 // Literally 25 times worse than the base pickaxe
	obj_flags = CONDUCTS_ELECTRICITY

	var/spoon_sip_size = 5

/obj/item/kitchen/spoon/Initialize(mapload)
	. = ..()
	create_reagents(5, INJECTABLE|OPENCONTAINER|DUNKABLE)

/obj/item/kitchen/spoon/add_context_interaction(datum/screentip_context/context, mob/user, atom/target)
	if(target.is_open_container())
		context.add_left_click_item_action("Empty spoonful", /obj/item/kitchen/spoon)
		context.add_right_click_item_action("Grab spoonful", /obj/item/kitchen/spoon)
	if(isliving(target) && reagents.total_volume > 0)
		context.add_left_click_item_action(target == user ? "Taste spoonful" : "Give spoonful", /obj/item/kitchen/spoon)

/obj/item/kitchen/spoon/update_overlays()
	. = ..()
	if(reagents.total_volume <= 0)
		return
	var/mutable_appearance/filled_overlay = mutable_appearance(icon, "[base_icon_state]_filled")
	filled_overlay.color = mix_color_from_reagents(reagents.reagent_list)
	. += filled_overlay

/obj/item/kitchen/spoon/attack(mob/living/target_mob, mob/living/user, params)
	if(!target_mob.reagents || reagents.total_volume <= 0)
		return  ..()

	if(target_mob == user)
		user.visible_message(
			span_notice("[user] scoops a spoonful into [user.p_their()] mouth."),
			span_notice("You scoop a spoonful into your mouth.")
		)

	else
		to_chat(target_mob, span_userdanger("[target_mob.is_blind() ? "Someone" : "[user]"] forces a spoon into your face!"))
		target_mob.balloon_alert(user, "feeding spoonful...")
		if(!do_after(user, 3 SECONDS, target_mob))
			target_mob.balloon_alert(user, "interrupted!")
			return TRUE

		to_chat(target_mob, span_userdanger("[target_mob.is_blind() ? "You are forced to" : "[user] forces you to"] swallow a spoonful of something!"))
		user.visible_message(
			span_danger("[user] scoops a spoonful into [target_mob]'s mouth."),
			span_notice("You scoop a spoonful into [target_mob]'s mouth.")
		)

	playsound(target_mob, 'sound/items/drink.ogg', rand(10,50), vary = TRUE)
	reagents.trans_to(target_mob, spoon_sip_size, methods = INGEST)
	if(reagents.total_volume <= 0)
		update_appearance(UPDATE_OVERLAYS)
	return TRUE

/obj/item/kitchen/spoon/pre_attack(atom/attacked_atom, mob/living/user, params)
	. = ..()
	if(.)
		return
	if(isliving(attacked_atom))
		return
	if(!attacked_atom.is_open_container())
		return
	if(reagents.total_volume <= 0)
		return

	var/amount_given = reagents.trans_to(attacked_atom, reagents.maximum_volume)
	if(amount_given >= reagents.total_volume)
		attacked_atom.balloon_alert(user, "spoon emptied")
	else if(amount_given > 0)
		attacked_atom.balloon_alert(user, "spoon partially emptied")
	else
		attacked_atom.balloon_alert(user, "it's full!")
	update_appearance(UPDATE_OVERLAYS)
	return TRUE

/obj/item/kitchen/spoon/pre_attack_secondary(atom/attacked_atom, mob/living/user, params)
	. = ..()
	if(. == SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN)
		return
	if(isliving(attacked_atom))
		return SECONDARY_ATTACK_CALL_NORMAL
	if(!attacked_atom.is_open_container())
		return SECONDARY_ATTACK_CALL_NORMAL

	if(reagents.total_volume >= reagents.maximum_volume || attacked_atom.reagents.total_volume <= 0)
		return SECONDARY_ATTACK_CALL_NORMAL

	if(attacked_atom.reagents.trans_to(src, reagents.maximum_volume))
		attacked_atom.balloon_alert(user, "grabbed spoonful")
	else
		attacked_atom.balloon_alert(user, "spoon is full!")
	update_appearance(UPDATE_OVERLAYS)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/datum/armor/kitchen_spoon
	fire = 50
	acid = 30

/obj/item/kitchen/spoon/soup_ladle
	name = "ladle"
	desc = "What is a ladle but a comically large spoon?"
	icon_state = "ladle"
	base_icon_state = "ladle"
	inhand_icon_state = "spoon"
	custom_price = 20
	spoon_sip_size = 3 // just a taste

/obj/item/kitchen/spoon/soup_ladle/Initialize(mapload)
	. = ..()
	create_reagents(SOUP_SERVING_SIZE + 5, INJECTABLE|OPENCONTAINER)

/obj/item/knife/kitchen
	name = "kitchen knife"
	desc = "A general purpose Chef's Knife made by SpaceCook Incorporated. Guaranteed to stay sharp for years to come."

/obj/item/kitchen/rollingpin
	name = "rolling pin"
	desc = "Used to knock out the Bartender."
	icon_state = "rolling_pin"
	worn_icon_state = "rolling_pin"

	force = 8
	throwforce = 10
	throw_speed = 3
	throw_range = 7
	stamina_damage = 40
	stamina_cost = 15
	stamina_critical_chance = 2

	custom_materials = list(/datum/material/wood = MINERAL_MATERIAL_AMOUNT * 1.5)
	w_class = WEIGHT_CLASS_NORMAL
	attack_verb_continuous = list("bashes", "batters", "bludgeons", "thrashes", "whacks")
	attack_verb_simple = list("bash", "batter", "bludgeon", "thrash", "whack")
	custom_price = 20
	tool_behaviour = TOOL_ROLLINGPIN
	pickup_sound = /datum/sound_effect/rolling_pin_pickup
	drop_sound = /datum/sound_effect/rolling_pin_drop

/obj/item/kitchen/rollingpin/suicide_act(mob/living/carbon/user)
	user.visible_message(span_suicide("[user] begins flattening [user.p_their()] head with \the [src]! It looks like [user.p_theyre()] trying to commit suicide!"))
	return BRUTELOSS
