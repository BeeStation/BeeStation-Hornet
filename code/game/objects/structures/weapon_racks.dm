/obj/item/wallframe/weapon_rack
	name = "weapon rack frame"
	desc = "A wooden rack designed to store weapons. Apply it to a wall to install it, weapon not included."
	icon = 'icons/obj/guns/weaponrack.dmi'
	icon_state = "rack"
	custom_materials = list(/datum/material/iron=2000)
	result_path = /obj/structure/weapon_rack
	pixel_shift = 32

GLOBAL_LIST_INIT(weapon_rack_states, list(
	/obj/item/gun/ballistic/shotgun/doublebarrel/improvised = "rack_ishotgun",
	/obj/item/gun/ballistic/shotgun/doublebarrel = "rack_dshotgun",
	/obj/item/gun/ballistic/shotgun/automatic/combat = "rack_cshotgun",
	/obj/item/gun/ballistic/shotgun/riot = "rack_riotshotgun",
	/obj/item/gun/ballistic/shotgun/lever_action = "rack_leveraction",
	/obj/item/gun/ballistic/shotgun = "rack_shotgun",
	/obj/item/gun/ballistic/rifle/leveraction/exploration = "rack_leverrifleshiny",
	/obj/item/gun/ballistic/rifle/leveraction = "rack_leverrifle",
	/obj/item/gun/ballistic/rifle/pipe = "rack_piperifle",
	/obj/item/gun/ballistic/rifle/boltaction = "rack_moistnugget",
	/obj/item/gun/ballistic/automatic/surplus = "rack_surplus",
	/obj/item/gun/ballistic/automatic/wt550 = "rack_wt550",
	/obj/item/gun/ballistic/sniper_rifle = "rack_sniper",
	/obj/item/gun/ballistic/rocketlauncher = "rack_rocketlauncher",
	/obj/item/pneumatic_cannon/speargun = "rack_speargun",
))

GLOBAL_LIST_INIT(weapon_rack_dshotgun_skins, list(
	"Ash" = "rack_dshotgun_f",
	"Faded Grey" = "rack_dshotgun_g",
	"Maple" = "rack_dshotgun_l",
	"Rosewood" = "rack_dshotgun_p",
))

/proc/get_weapon_rack_state(obj/item/weapon)
	if(istype(weapon, /obj/item/gun/ballistic))
		var/obj/item/gun/ballistic/gun = weapon
		if(gun.sawn_off)
			return null
	if(istype(weapon, /obj/item/gun/ballistic/shotgun/doublebarrel) && weapon.current_skin && GLOB.weapon_rack_dshotgun_skins[weapon.current_skin])
		return GLOB.weapon_rack_dshotgun_skins[weapon.current_skin]
	for(var/gun_type in GLOB.weapon_rack_states)
		if(istype(weapon, gun_type))
			return GLOB.weapon_rack_states[gun_type]
	return null

/obj/structure/weapon_rack
	name = "weapon rack"
	desc = "A hardwood plaque designed to remind the viewer that what you have will hurt them."
	icon = 'icons/obj/guns/weaponrack.dmi'
	icon_state = "rack"
	anchored = TRUE
	density = FALSE
	layer = WALL_OBJ_LAYER

	/// The actual item on the rack
	var/obj/item/held_weapon
	/// Type path used by Premade racks to create their mounted weapon
	var/held_weapon_type
	var/written_text = ""

/obj/structure/weapon_rack/Initialize(mapload, ndir, building)
	. = ..()
	if(building)
		setDir(ndir)

	if(held_weapon_type)
		held_weapon = new held_weapon_type(src)
		held_weapon_type = null
		update_rack_icon()

/obj/structure/weapon_rack/Destroy()
	if(held_weapon)
		held_weapon.forceMove(drop_location())
		held_weapon = null
	return ..()

/obj/structure/weapon_rack/proc/update_rack_icon()
	var/new_state = held_weapon ? get_weapon_rack_state(held_weapon) : null
	icon_state = new_state || "rack"

/obj/structure/weapon_rack/examine(mob/user)
	. = ..()
	if(held_weapon)
		. += span_notice("It has [held_weapon] mounted on it.")
	if(written_text)
		. += span_notice("It has an inscription:\n[written_text]")
	. += span_notice("It's secured to the wall. A <b>wrench</b> could detach it.")
	. += span_notice("You could write an inscription on it with a <b>pen</b>.")

/obj/structure/weapon_rack/attackby(obj/item/attacking_item, mob/user, list/modifiers)
	if(iscyborg(user))
		return ..()

	if(istype(attacking_item, /obj/item/pen))
		var/new_text = stripped_input(user, "Write an inscription on \the [src]:", "Inscription", written_text, 200)
		if(isnull(new_text) || !user.Adjacent(src) || user.incapacitated || !user.is_holding(attacking_item))
			return TRUE
		written_text = new_text
		if(new_text)
			to_chat(user, span_notice("You write an inscription on \the [src]."))
		else
			to_chat(user, span_notice("You clear the inscription on \the [src]."))
		return TRUE

	var/new_state = get_weapon_rack_state(attacking_item)
	// Returning TRUE for guns prevents the attack chain from firing them at the rack.
	if(!new_state)
		if(attacking_item.tool_behaviour == TOOL_WRENCH)
			return ..()
		if(istype(attacking_item, /obj/item/gun))
			to_chat(user, span_warning("[attacking_item] does not fit on \the [src]."))
			return TRUE
		return ..()

	if(held_weapon)
		to_chat(user, span_warning("\The [src] already has \a [held_weapon] on it."))
		return TRUE

	to_chat(user, span_notice("You start placing \the [attacking_item] on \the [src]..."))
	if(!do_after(user, 3 SECONDS, target = src))
		return TRUE

	if(held_weapon || !user.is_holding(attacking_item))
		return TRUE

	if(!user.transferItemToLoc(attacking_item, src))
		return TRUE

	held_weapon = attacking_item
	to_chat(user, span_notice("You place \the [attacking_item] on \the [src]."))
	update_rack_icon()
	return TRUE

/obj/structure/weapon_rack/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(iscyborg(user) || !held_weapon || !user.Adjacent(src))
		return

	to_chat(user, span_notice("You start taking \the [held_weapon] down from \the [src]..."))
	if(!do_after(user, 3 SECONDS, target = src))
		return
	if(!held_weapon)
		return

	var/obj/item/taken = held_weapon
	held_weapon = null
	update_rack_icon()

	if(!user.put_in_hands(taken))
		taken.forceMove(drop_location())
		to_chat(user, span_notice("You don't have a free hand, so \the [taken] falls to the ground."))
		return TRUE
	to_chat(user, span_notice("You take \the [taken] from \the [src]."))

	if(HAS_TRAIT(user, TRAIT_CLUMSY) && istype(taken, /obj/item/gun) && prob(50))
		var/obj/item/gun/gun = taken
		if(gun.can_shoot())
			to_chat(user, span_userdanger("You fumble \the [gun] as you pull it off the rack and it goes off, shooting you!"))
			gun.process_fire(user, user, FALSE, null, pick(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_CHEST))
			user.dropItemToGround(gun, TRUE)
	return TRUE

/obj/structure/weapon_rack/wrench_act(mob/living/user, obj/item/tool)
	to_chat(user, span_notice("You start detaching \the [src] from the wall..."))
	if(!tool.use_tool(src, user, 3 SECONDS, volume = 50))
		return ITEM_INTERACT_SUCCESS
	to_chat(user, span_notice("You detach \the [src] from the wall."))
	var/obj/item/wallframe/weapon_rack/frame = new(drop_location())
	transfer_fingerprints_to(frame)
	qdel(src)
	return ITEM_INTERACT_SUCCESS

// Premade map placers

/obj/structure/weapon_rack/premade

/obj/structure/weapon_rack/premade/shotgun
	icon_state = "rack_shotgun"
	held_weapon_type = /obj/item/gun/ballistic/shotgun

/obj/structure/weapon_rack/premade/riot
	icon_state = "rack_riotshotgun"
	held_weapon_type = /obj/item/gun/ballistic/shotgun/riot

/obj/structure/weapon_rack/premade/shotgun/double
	icon_state = "rack_dshotgun"
	held_weapon_type = /obj/item/gun/ballistic/shotgun/doublebarrel

/obj/structure/weapon_rack/premade/shotgun/improvised
	icon_state = "rack_ishotgun"
	held_weapon_type = /obj/item/gun/ballistic/shotgun/doublebarrel/improvised

/obj/structure/weapon_rack/premade/shotgun/combat
	icon_state = "rack_cshotgun"
	held_weapon_type = /obj/item/gun/ballistic/shotgun/automatic/combat

/obj/structure/weapon_rack/premade/pipe
	icon_state = "rack_piperifle"
	held_weapon_type = /obj/item/gun/ballistic/rifle/pipe

/obj/structure/weapon_rack/premade/leverrifle
	icon_state = "rack_leverrifle"
	held_weapon_type = /obj/item/gun/ballistic/rifle/leveraction

/obj/structure/weapon_rack/premade/leverrifle_exploration
	icon_state = "rack_leverrifleshiny"
	held_weapon_type = /obj/item/gun/ballistic/rifle/leveraction/exploration

/obj/structure/weapon_rack/premade/leveraction
	icon_state = "rack_leveraction"
	held_weapon_type = /obj/item/gun/ballistic/shotgun/lever_action

/obj/structure/weapon_rack/premade/surplus
	icon_state = "rack_surplus"
	held_weapon_type = /obj/item/gun/ballistic/automatic/surplus

/obj/structure/weapon_rack/premade/mosin
	icon_state = "rack_moistnugget"
	held_weapon_type = /obj/item/gun/ballistic/rifle/boltaction

/obj/structure/weapon_rack/premade/wt550
	icon_state = "rack_wt550"
	held_weapon_type = /obj/item/gun/ballistic/automatic/wt550

/obj/structure/weapon_rack/premade/sniper
	icon_state = "rack_sniper"
	held_weapon_type = /obj/item/gun/ballistic/sniper_rifle

/obj/structure/weapon_rack/premade/rocketlauncher
	icon_state = "rack_rocketlauncher"
	held_weapon_type = /obj/item/gun/ballistic/rocketlauncher

/obj/structure/weapon_rack/premade/speargun
	icon_state = "rack_speargun"
	held_weapon_type = /obj/item/pneumatic_cannon/speargun


// Shotgun skin variants

/obj/structure/weapon_rack/premade/shotgun/skins

/obj/structure/weapon_rack/premade/shotgun/skins/ash
	icon_state = "rack_dshotgun_f"
	held_weapon_type = /obj/item/gun/ballistic/shotgun/doublebarrel

/obj/structure/weapon_rack/premade/shotgun/skins/ash/Initialize(mapload, ndir, building)
	. = ..()
	if(held_weapon)
		var/obj/item/gun/ballistic/shotgun/doublebarrel/skin_gun = held_weapon
		skin_gun.current_skin = "Ash"
		skin_gun.update_icon()
		update_rack_icon()

/obj/structure/weapon_rack/premade/shotgun/skins/grey
	icon_state = "rack_dshotgun_g"
	held_weapon_type = /obj/item/gun/ballistic/shotgun/doublebarrel

/obj/structure/weapon_rack/premade/shotgun/skins/grey/Initialize(mapload, ndir, building)
	. = ..()
	if(held_weapon)
		var/obj/item/gun/ballistic/shotgun/doublebarrel/skin_gun = held_weapon
		skin_gun.current_skin = "Faded Grey"
		skin_gun.update_icon()
		update_rack_icon()

/obj/structure/weapon_rack/premade/shotgun/skins/maple
	icon_state = "rack_dshotgun_l"
	held_weapon_type = /obj/item/gun/ballistic/shotgun/doublebarrel

/obj/structure/weapon_rack/premade/shotgun/skins/maple/Initialize(mapload, ndir, building)
	. = ..()
	if(held_weapon)
		var/obj/item/gun/ballistic/shotgun/doublebarrel/skin_gun = held_weapon
		skin_gun.current_skin = "Maple"
		skin_gun.update_icon()
		update_rack_icon()

/obj/structure/weapon_rack/premade/shotgun/skins/rosewood
	icon_state = "rack_dshotgun_p"
	held_weapon_type = /obj/item/gun/ballistic/shotgun/doublebarrel

/obj/structure/weapon_rack/premade/shotgun/skins/rosewood/Initialize(mapload, ndir, building)
	. = ..()
	if(held_weapon)
		var/obj/item/gun/ballistic/shotgun/doublebarrel/skin_gun = held_weapon
		skin_gun.current_skin = "Rosewood"
		skin_gun.update_icon()
		update_rack_icon()
