/obj/item/wallframe/weapon_rack
	name = "weapon rack frame"
	desc = "A wooden rack designed to store weapons. Apply it to a wall to install it, weapon not included."
	icon = 'icons/obj/guns/weaponrack.dmi'
	icon_state = "rack"
	custom_materials = list(/datum/material/iron=2000)
	result_path = /obj/structure/weapon_rack
	wall_external = TRUE

/obj/structure/weapon_rack
	name = "weapon rack"
	desc = "A hardwood plaque designed to remind the viewer that what you have will hurt them."
	icon = 'icons/obj/guns/weaponrack.dmi'
	icon_state = "rack"
	anchored = TRUE
	density = FALSE
	layer = WALL_OBJ_LAYER

	var/obj/item/held_weapon
	var/written_text = ""

/obj/structure/weapon_rack/Initialize(mapload, ndir, building)
	. = ..()
	if(building)
		setDir(ndir)
	if(held_weapon)
		held_weapon = new held_weapon(src)
		icon_state = "rack_" + held_weapon.icon_state

/obj/structure/weapon_rack/examine(mob/user)
	. = ..()
	if(held_weapon)
		. += span_notice("It has [held_weapon] mounted on it.")
	if(written_text)
		. += span_notice("It has an inscription:\n[written_text]")
	. += span_notice("It's secured to the wall. A <b>wrench</b> could detach it.")

/obj/structure/weapon_rack/attackby(obj/item/attacking_item, mob/user)
	if(iscyborg(user))
		return

	if(istype(attacking_item, /obj/item/pen))
		var/new_text = stripped_input(user, "Write an inscription on \the [src]:", "Inscription", written_text, 200)
		if(!isnull(new_text))
			written_text = new_text
			if(new_text)
				to_chat(user, span_notice("You write an inscription on \the [src]."))
			else
				to_chat(user, span_notice("You clear the inscription on \the [src]."))
		return

	if(held_weapon)
		to_chat(user, span_notice("\The [src] already has \a [held_weapon] on it."))
		return

	if(!((initial(icon_state) + "_[attacking_item.icon_state]") in icon_states(icon)))
		to_chat(user, span_notice("[attacking_item] does not fit on \the [src]."))
		return

	to_chat(user, span_notice("You start placing \the [attacking_item] on \the [src]..."))
	if(!do_after(user, 3 SECONDS, target = src))
		return

	if(held_weapon)
		to_chat(user, span_notice("\The [src] already has \a [held_weapon] on it."))
		return

	if(!user.transferItemToLoc(attacking_item, src))
		return
	held_weapon = attacking_item
	to_chat(user, span_notice("You place \the [attacking_item] on \the [src]."))
	icon_state = "rack_" + attacking_item.icon_state

/obj/structure/weapon_rack/attack_hand(mob/user, list/modifiers)
	if(iscyborg(user))
		return
	if(!held_weapon)
		return

	if(user.Adjacent(src))
		to_chat(user, span_notice("You start removing \the [held_weapon] from \the [src]..."))
		if(!do_after(user, 3 SECONDS, target = src))
			return
		if(!held_weapon)
			return

		var/obj/item/W = held_weapon
		held_weapon = null
		icon_state = "rack"

		if(HAS_TRAIT(user, TRAIT_CLUMSY) && istype(W, /obj/item/gun) && prob(60))
			var/obj/item/gun/G = W
			if(user.put_in_hands(G))
				user.visible_message(
					span_danger("[user] fumbles \the [G] as they pull it off the rack and it goes off in their face!"),
					span_userdanger("You fumble \the [G] as you pull it off the rack and it goes off in your face!"))
				G.process_fire(user, user, FALSE, null, BODY_ZONE_HEAD)
				return
			W.forceMove(drop_location())
			to_chat(user, span_notice("You don't have a free hand, so \the [W] falls to the ground."))
			return

		if(!user.put_in_hands(W))
			W.forceMove(drop_location())
			to_chat(user, span_notice("You don't have a free hand, so \the [W] falls to the ground."))
		else
			to_chat(user, span_notice("You take \the [W] from \the [src]."))
	else
		var/obj/item/W = held_weapon
		held_weapon = null
		icon_state = "rack"
		W.forceMove(drop_location())
		to_chat(user, span_notice("You telekinetically remove \the [W] from \the [src]."))

/obj/structure/weapon_rack/wrench_act(mob/living/user, obj/item/I)
	if(!user.Adjacent(src))
		return FALSE
	I.play_tool_sound(src)
	to_chat(user, span_notice("You detach \the [src] from the wall."))
	for(var/obj/item/O in contents)
		O.forceMove(drop_location())
	new /obj/item/wallframe/weapon_rack(drop_location())
	qdel(src)
	return TRUE


// Premade map placers

/obj/structure/weapon_rack/premade

/obj/structure/weapon_rack/premade/shotgun
	icon_state = "rack_shotgun"
	held_weapon = /obj/item/gun/ballistic/shotgun

/obj/structure/weapon_rack/premade/riot
	icon_state = "rack_riotshotgun"
	held_weapon = /obj/item/gun/ballistic/shotgun/riot

/obj/structure/weapon_rack/premade/shotgun/double
	icon_state = "rack_dshotgun"
	held_weapon = /obj/item/gun/ballistic/shotgun/doublebarrel

/obj/structure/weapon_rack/premade/shotgun/improvised
	icon_state = "rack_ishotgun"
	held_weapon = /obj/item/gun/ballistic/shotgun/doublebarrel/improvised

/obj/structure/weapon_rack/premade/shotgun/combat
	icon_state = "rack_cshotgun"
	held_weapon = /obj/item/gun/ballistic/shotgun/automatic/combat

/obj/structure/weapon_rack/premade/pipe
	icon_state = "rack_piperifle"
	held_weapon = /obj/item/gun/ballistic/rifle/pipe

/obj/structure/weapon_rack/premade/leverrifle
	icon_state = "rack_leverrifle"
	held_weapon = /obj/item/gun/ballistic/rifle/leveraction

/obj/structure/weapon_rack/premade/leverrifle_exploration
	icon_state = "rack_leverrifleshiny"
	held_weapon = /obj/item/gun/ballistic/rifle/leveraction/exploration

/obj/structure/weapon_rack/premade/leveraction
	icon_state = "rack_leveraction"
	held_weapon = /obj/item/gun/ballistic/shotgun/lever_action

/obj/structure/weapon_rack/premade/surplus
	icon_state = "rack_surplus"
	held_weapon = /obj/item/gun/ballistic/automatic/surplus

/obj/structure/weapon_rack/premade/mosin
	icon_state = "rack_moistnugget"
	held_weapon = /obj/item/gun/ballistic/rifle/boltaction

/obj/structure/weapon_rack/premade/wt550
	icon_state = "rack_wt550"
	held_weapon = /obj/item/gun/ballistic/automatic/wt550

/obj/structure/weapon_rack/premade/sniper
	icon_state = "rack_sniper"
	held_weapon = /obj/item/gun/ballistic/sniper_rifle

/obj/structure/weapon_rack/premade/rocketlauncher
	icon_state = "rack_rocketlauncher"
	held_weapon = /obj/item/gun/ballistic/rocketlauncher

/obj/structure/weapon_rack/premade/speargun
	icon_state = "rack_speargun"
	held_weapon = /obj/item/pneumatic_cannon/speargun


// Shotgun skin variants

/obj/structure/weapon_rack/premade/shotgun/skins

/obj/structure/weapon_rack/premade/shotgun/skins/ash
	icon_state = "rack_dshotgun_f"
	held_weapon = /obj/item/gun/ballistic/shotgun/doublebarrel

/obj/structure/weapon_rack/premade/shotgun/skins/ash/Initialize(mapload, ndir, building)
	. = ..()
	if(held_weapon)
		held_weapon.current_skin = "Ash"
		held_weapon.update_icon()
		icon_state = "rack_" + held_weapon.icon_state

/obj/structure/weapon_rack/premade/shotgun/skins/grey
	icon_state = "rack_dshotgun_g"
	held_weapon = /obj/item/gun/ballistic/shotgun/doublebarrel

/obj/structure/weapon_rack/premade/shotgun/skins/grey/Initialize(mapload, ndir, building)
	. = ..()
	if(held_weapon)
		held_weapon.current_skin = "Faded Grey"
		held_weapon.update_icon()
		icon_state = "rack_" + held_weapon.icon_state

/obj/structure/weapon_rack/premade/shotgun/skins/maple
	icon_state = "rack_dshotgun_l"
	held_weapon = /obj/item/gun/ballistic/shotgun/doublebarrel

/obj/structure/weapon_rack/premade/shotgun/skins/maple/Initialize(mapload, ndir, building)
	. = ..()
	if(held_weapon)
		held_weapon.current_skin = "Maple"
		held_weapon.update_icon()
		icon_state = "rack_" + held_weapon.icon_state

/obj/structure/weapon_rack/premade/shotgun/skins/rosewood
	icon_state = "rack_dshotgun_p"
	held_weapon = /obj/item/gun/ballistic/shotgun/doublebarrel

/obj/structure/weapon_rack/premade/shotgun/skins/rosewood/Initialize(mapload, ndir, building)
	. = ..()
	if(held_weapon)
		held_weapon.current_skin = "Rosewood"
		held_weapon.update_icon()
		icon_state = "rack_" + held_weapon.icon_state
