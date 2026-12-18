/obj/projectile/bullet/incendiary
	damage = 20
	var/fire_stacks = 4
	/// If TRUE, the projectile leaves hotspots as it travels.
	var/leaves_fire_trail = FALSE

/obj/projectile/bullet/incendiary/on_hit(atom/target, blocked = FALSE)
	. = ..()
	if(iscarbon(target))
		var/mob/living/carbon/M = target
		M.adjust_fire_stacks(fire_stacks)
		M.ignite_mob()

/obj/projectile/bullet/incendiary/Move()
	. = ..()
	if(!leaves_fire_trail)
		return
	var/turf/location = get_turf(src)
	if(location)
		new /obj/effect/hotspot(location)
		location.hotspot_expose(700, 50, 1)
