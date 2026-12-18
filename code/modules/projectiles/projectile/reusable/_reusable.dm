/obj/projectile/bullet/reusable
	embed_type = null
	name = "reusable bullet"
	desc = "How do you even reuse a bullet?"
	var/ammo_type = /obj/item/ammo_casing/caseless
	var/dropped = FALSE
	impact_effect_type = null

/obj/projectile/bullet/reusable/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_PROJECTILE_ON_SPAWN_EMBEDDED, PROC_REF(on_spawn_embedded))

/// The embed spawned our item as its shrapnel, so we don't drop another one
/obj/projectile/bullet/reusable/proc/on_spawn_embedded(datum/source, obj/item/payload)
	SIGNAL_HANDLER
	dropped = TRUE

/obj/projectile/bullet/reusable/on_hit(atom/target, blocked = FALSE)
	. = ..()
	handle_drop()

/obj/projectile/bullet/reusable/on_range()
	handle_drop()
	..()

/obj/projectile/bullet/reusable/proc/handle_drop()
	if(!dropped)
		var/turf/T = get_turf(src)
		new ammo_type(T)
		dropped = TRUE
