/obj/item/ammo_casing/caseless/foam_dart
	name = "foam dart"
	desc = "It's nerf or nothing! Ages 8 and up."
	projectile_type = /obj/projectile/bullet/reusable/foam_dart
	caliber = "foam_dart"
	icon = 'icons/obj/guns/toy.dmi'
	icon_state = "foamdart"
	custom_materials = list(/datum/material/iron = 11.25)
	harmful = FALSE
	embed_type = /datum/embedding/foam_dart
	var/modified = FALSE

/obj/item/ammo_casing/caseless/foam_dart/update_icon_state()
	. = ..()
	if (modified)
		icon_state = "foamdart_empty"
		if(loaded_projectile)
			loaded_projectile.icon_state = "foamdart_empty"
	else
		icon_state = initial(icon_state)
		if(loaded_projectile)
			loaded_projectile.icon_state = initial(loaded_projectile.icon_state)

/obj/item/ammo_casing/caseless/foam_dart/update_desc(updates)
	. = ..() //the parent rebuilds desc from initial(), so ours has to be applied afterwards
	desc = modified ? "It's nerf or nothing! ... Although, this one doesn't look too safe." : "It's nerf or nothing! Ages 8 and up."


/obj/item/ammo_casing/caseless/foam_dart/attackby(obj/item/A, mob/user, list/modifiers)
	var/obj/projectile/bullet/reusable/foam_dart/FD = loaded_projectile
	if (A.tool_behaviour == TOOL_SCREWDRIVER && !modified)
		modified = TRUE
		FD.modified = TRUE
		FD.damage_type = BRUTE
		to_chat(user, span_notice("You pop the safety cap off [src]."))
		update_appearance()
	else if (istype(A, /obj/item/pen))
		if(modified)
			if(!FD.pen)
				harmful = TRUE
				if(!user.transferItemToLoc(A, FD))
					return
				FD.pen = A
				FD.damage = 5
				FD.nodamage = FALSE
				to_chat(user, span_notice("You insert [A] into [src]."))
			else
				to_chat(user, span_warning("There's already something in [src]."))
		else
			to_chat(user, span_warning("The safety cap prevents you from inserting [A] into [src]."))
	else
		return ..()

/obj/item/ammo_casing/caseless/foam_dart/attack_self(mob/living/user)
	var/obj/projectile/bullet/reusable/foam_dart/FD = loaded_projectile
	if(FD.pen)
		FD.damage = initial(FD.damage)
		FD.nodamage = initial(FD.nodamage)
		user.put_in_hands(FD.pen)
		to_chat(user, span_notice("You remove [FD.pen] from [src]."))
		FD.pen = null

/obj/item/ammo_casing/caseless/foam_dart/riot
	name = "riot foam dart"
	desc = "Whose smart idea was it to use toys as crowd control? Ages 18 and up."
	projectile_type = /obj/projectile/bullet/reusable/foam_dart/riot
	icon_state = "foamdart_riot"
	embed_type = /datum/embedding/foam_dart/riot
	custom_materials = list(/datum/material/iron = 1125)
