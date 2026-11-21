/obj/item/ammo_casing/proc/fire_casing(atom/target, mob/living/user, list/modifiers, spread, quiet, zone_override, atom/fired_from)
	var/targloc = get_turf(target)
	ready_proj(target, user, quiet, zone_override, fired_from)
	if(pellets == 1)
		if(!throw_proj(target, targloc, user, modifiers, (spread + variance) * (rand() - 0.5)))
			return FALSE
	else
		if(isnull(loaded_projectile))
			return FALSE
		AddComponent(/datum/component/pellet_cloud, projectile_type, pellets)
		SEND_SIGNAL(src, COMSIG_PELLET_CLOUD_INIT, target, user, fired_from, !even_distribution, spread + variance, zone_override, modifiers)
	if(click_cooldown_override)
		user.changeNext_move(click_cooldown_override)
	else
		user.changeNext_move(CLICK_CD_RANGE)
	if(exists)
		user.newtonian_move(get_dir(target, user))
	update_icon()
	return TRUE

/obj/item/ammo_casing/proc/ready_proj(atom/target, mob/living/user, quiet, zone_override = "", atom/fired_from)
	if (!loaded_projectile)
		return
	loaded_projectile.original = target
	loaded_projectile.firer = user
	loaded_projectile.fired_from = fired_from
	if (zone_override)
		loaded_projectile.def_zone = zone_override
	else
		loaded_projectile.def_zone = user.get_combat_bodyzone(target)
	loaded_projectile.suppressed = quiet

	if(reagents && loaded_projectile.reagents)
		reagents.trans_to(loaded_projectile, reagents.total_volume, transfered_by = user) //For chemical darts/bullets
		qdel(reagents)

/obj/item/ammo_casing/proc/throw_proj(atom/target, turf/targloc, mob/living/user, list/modifiers, spread)
	var/turf/current_location = get_turf(user)
	if (!istype(targloc) || !istype(current_location) || !loaded_projectile)
		return FALSE

	var/firing_dir
	if(loaded_projectile.firer)
		firing_dir = loaded_projectile.firer.dir
	if(!loaded_projectile.suppressed && firing_effect_type)
		new firing_effect_type(get_turf(src), firing_dir)

	var/direct_target
	if(target && current_location.Adjacent(targloc, target=targloc, mover=src)) //if the target is right on our location or adjacent (including diagonally if reachable) we'll skip the travelling code in the proj's fire()
		direct_target = target
	if(!direct_target)
		loaded_projectile.preparePixelProjectile(target, user, modifiers, spread)
	var/obj/projectile/loaded_projectile_cache = loaded_projectile
	loaded_projectile = null
	loaded_projectile_cache.fire(null, direct_target)
	return TRUE

/obj/item/ammo_casing/proc/spread(turf/target, turf/current, distro)
	var/dx = abs(target.x - current.x)
	var/dy = abs(target.y - current.y)
	return locate(target.x + round(gaussian(0, distro) * (dy+2)/8, 1), target.y + round(gaussian(0, distro) * (dx+2)/8, 1), target.z)

/obj/item/ammo_casing/screwdriver_act(mob/living/user, obj/item/I)
	user.visible_message(span_danger("[user] hits the [src]'s primer with [user.p_their()] [I]!"))
	if(!user.is_holding(src))
		to_chat(user, span_warning("You need to pickup \the [src] first!"))
		return
	if(prob(75))
		fire_casing(get_step(src, user.dir), user, spread = rand(-40, 40))
		if(iscarbon(user))
			var/mob/living/carbon/C = user
			var/obj/item/bodypart/affecting = C.get_holding_bodypart_of_item(src)
			C.apply_damage(rand(5, 10), BRUTE, affecting)
	else
		user.visible_message(span_danger("[user]'s [I] slips!"))
		fire_casing(user, user)

/obj/item/ammo_casing/caseless/screwdriver_act(mob/living/user, /obj/item/I)
	return // No launching arrows with screwdrivers!
