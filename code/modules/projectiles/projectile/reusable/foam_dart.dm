/obj/projectile/bullet/reusable/foam_dart
	name = "foam dart"
	desc = "I hope you're wearing eye protection."
	damage = 0 // It's a damn toy.
	damage_type = OXY
	nodamage = TRUE
	icon = 'icons/obj/guns/toy.dmi'
	icon_state = "foamdart_proj"
	ammo_type = /obj/item/ammo_casing/caseless/foam_dart
	range = 10
	shrapnel_type = /obj/item/ammo_casing/caseless/foam_dart
	embed_type = /datum/embedding/foam_dart
	embed_falloff_tile = 0
	martial_arts_no_deflect = TRUE
	bleed_force = 0
	var/modified = FALSE
	var/obj/item/pen/pen = null

/datum/embedding/foam_dart
	embed_chance = 85
	fall_chance = 2
	jostle_chance = 0
	ignore_throwspeed_threshold = TRUE
	pain_mult = 0
	jostle_pain_mult = 0
	rip_time = 0.5 SECONDS

/obj/projectile/bullet/reusable/foam_dart/handle_drop()
	if(dropped)
		return
	dropped = TRUE
	prepare_casing(new ammo_type(get_turf(src)))

/obj/projectile/bullet/reusable/foam_dart/on_spawn_embedded(datum/source, obj/item/payload)
	. = ..()
	prepare_casing(payload)

/// Copies our modifications onto the dart we leave behind
/obj/projectile/bullet/reusable/foam_dart/proc/prepare_casing(obj/item/ammo_casing/caseless/foam_dart/newcasing)
	newcasing.modified = modified
	var/obj/projectile/bullet/reusable/foam_dart/newdart = newcasing.loaded_projectile
	newdart.modified = modified
	if(modified)
		newdart.damage = 5
		newdart.nodamage = FALSE
	newdart.damage_type = damage_type
	if(pen)
		newdart.pen = pen
		pen.forceMove(newdart)
		pen = null
	newdart.update_appearance()


/obj/projectile/bullet/reusable/foam_dart/Destroy()
	pen = null
	return ..()

/obj/projectile/bullet/reusable/foam_dart/riot
	name = "riot foam dart"
	icon_state = "foamdart_riot_proj"
	ammo_type = /obj/item/ammo_casing/caseless/foam_dart/riot
	shrapnel_type = /obj/item/ammo_casing/caseless/foam_dart/riot
	embed_type = /datum/embedding/foam_dart/riot
	nodamage = FALSE
	stamina = 25
	martial_arts_no_deflect = FALSE

/datum/embedding/foam_dart/riot
	fall_chance = 1.5
	jostle_chance = 5
	pain_mult = 1
	jostle_pain_mult = 4 // These things are heavy and weigh you down a bit when stuck
	pain_stam_pct = 1
	rip_time = 1 SECONDS
