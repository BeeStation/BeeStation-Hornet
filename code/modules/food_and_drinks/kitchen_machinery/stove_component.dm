/**
 * # Stove Component
 *
 * Makes the attached object a stove
 *
 * Pots can be put on the stove to make soup, and attack-handing it will start processing
 * where it will heat up the pot's reagents inside
 */
/datum/component/stove
	/// Whether we're currently cooking
	VAR_FINAL/on = FALSE
	/// A reference to the current soup pot overtop
	VAR_FINAL/obj/item/container
	/// A particle holder for the smoke that comes out of the soup while a container is cooking.
	VAR_FINAL/obj/effect/abstract/particle_holder/soup_smoke
	/// Typepath of particles to use for the particle holder.
	VAR_FINAL/particle_type = /particles/smoke/steam/mild
	/// Ref to our looping sound played when cooking
	VAR_FINAL/datum/looping_sound/soup/soup_sound
	/// The color of the flames around the burner.
	var/flame_color = "#006eff"
	/// Container's pixel x when placed on the stove
	var/container_x = 0
	/// Container's pixel y when placed on the stove
	var/container_y = 8
	/// Modifies how much temperature is exposed to the reagents, and in turn modifies how fast the reagents are heated.
	var/heat_coefficient = 0.033

/datum/component/stove/Initialize(container_x = 0, container_y = 8, obj/item/spawn_container)
	if(!ismachinery(parent))
		return COMPONENT_INCOMPATIBLE

	src.container_x = container_x
	src.container_y = container_y

	// To allow maploaded pots on top of your stove.
	if(spawn_container)
		spawn_container.forceMove(parent)
		add_container(spawn_container)

	soup_sound = new(parent)

/datum/component/stove/Destroy()
	QDEL_NULL(soup_sound)
	return ..()

/datum/component/stove/RegisterWithParent()
	RegisterSignal(parent, COMSIG_ATOM_ATTACKBY, PROC_REF(on_attackby))
	RegisterSignal(parent, COMSIG_ATOM_ATTACK_HAND_SECONDARY, PROC_REF(on_attack_hand_secondary))
	RegisterSignal(parent, COMSIG_ATOM_EXITED, PROC_REF(on_exited))
	RegisterSignal(parent, COMSIG_ATOM_UPDATE_OVERLAYS, PROC_REF(on_overlay_update))
	RegisterSignal(parent, COMSIG_OBJ_DECONSTRUCT, PROC_REF(on_deconstructed))
	RegisterSignal(parent, COMSIG_MACHINERY_REFRESH_PARTS, PROC_REF(on_refresh_parts))
	RegisterSignal(parent, COMSIG_ATOM_ADD_CONTEXT, PROC_REF(on_requesting_context))

/datum/component/stove/UnregisterFromParent()
	if(!QDELING(parent))
		var/obj/machinery/real_parent = parent
		container.forceMove(real_parent.drop_location())

	QDEL_NULL(soup_smoke)

	UnregisterSignal(parent, list(
		COMSIG_ATOM_ATTACK_HAND_SECONDARY,
		COMSIG_OBJ_DECONSTRUCT,
		COMSIG_ATOM_EXITED,
		COMSIG_ATOM_UPDATE_OVERLAYS,
		COMSIG_ATOM_ATTACKBY,
		COMSIG_MACHINERY_REFRESH_PARTS,
		COMSIG_ATOM_ADD_CONTEXT
	))

/datum/component/stove/proc/on_requesting_context(datum/source, datum/screentip_context/context, mob/user)
	SIGNAL_HANDLER

	if(!context.held_item)
		context.add_right_click_action(on ? "Turn off burners" : "Turn on burners")
	else if(context.held_item.is_open_container())
		context.add_left_click_item_action("Place onto stove", /obj/item/)

/datum/component/stove/process(delta_time)
	var/obj/machinery/real_parent = parent
	if(real_parent.machine_stat & NOPOWER)
		turn_off()
		return

	container?.reagents.expose_temperature(SOUP_BURN_TEMP + 80, heat_coefficient)
	real_parent.use_power(real_parent.active_power_usage)

	var/turf/stove_spot = real_parent.loc
	if(isturf(stove_spot))
		stove_spot.hotspot_expose(SOUP_BURN_TEMP + 80, 100)

/datum/component/stove/proc/turn_on()
	var/obj/machinery/real_parent = parent
	if(real_parent.machine_stat & (BROKEN|NOPOWER))
		return
	START_PROCESSING(SSmachines, src)
	on = TRUE
	real_parent.update_appearance(UPDATE_OVERLAYS)

/datum/component/stove/proc/turn_off()
	var/obj/machinery/real_parent = parent
	STOP_PROCESSING(SSmachines, src)
	on = FALSE
	real_parent.update_appearance(UPDATE_OVERLAYS)

/datum/component/stove/proc/on_attack_hand_secondary(obj/machinery/source)
	SIGNAL_HANDLER

	var/obj/machinery/real_parent = parent
	if(on)
		turn_off()

	else if(real_parent.machine_stat & (BROKEN|NOPOWER))
		real_parent.balloon_alert_to_viewers("no power!")
		return COMPONENT_SECONDARY_CANCEL_ATTACK_CHAIN

	else
		turn_on()

	real_parent.balloon_alert_to_viewers("burners [on ? "on" : "off"]")
	playsound(real_parent, 'sound/machines/click.ogg', 30, TRUE)
	playsound(real_parent, on ? 'sound/items/welderactivate.ogg' : 'sound/items/welderdeactivate.ogg', 15, TRUE)

	return COMPONENT_SECONDARY_CANCEL_ATTACK_CHAIN

/datum/component/stove/proc/on_attackby(obj/machinery/source, obj/item/attacking_item, mob/user, params)
	SIGNAL_HANDLER

	if(!attacking_item.is_open_container())
		return
	if(!isnull(container))
		to_chat(user, span_warning("You wouldn't dare try to cook two things on the same stove simultaneously. \
			What if it cross contaminates?"))
		return COMPONENT_NO_AFTERATTACK

	if(user.transferItemToLoc(attacking_item, parent))
		add_container(attacking_item, user)
		to_chat(user, span_notice("You put [attacking_item] onto [parent]."))
	return COMPONENT_NO_AFTERATTACK

/datum/component/stove/proc/on_exited(obj/machinery/source, atom/movable/gone, direction)
	SIGNAL_HANDLER

	if(gone == container)
		remove_container()

/datum/component/stove/proc/on_deconstructed(obj/machinery/source)
	SIGNAL_HANDLER

	container.forceMove(source.drop_location())

/datum/component/stove/proc/on_overlay_update(obj/machinery/source, list/overlays)
	SIGNAL_HANDLER

	update_smoke()

	if(!on)
		return

	var/obj/real_parent = parent

	// Flames around the pot
	var/mutable_appearance/flames = mutable_appearance(real_parent.icon, "[real_parent.base_icon_state]_on_flame", alpha = real_parent.alpha)
	flames.color = flame_color
	overlays += flames
	overlays += emissive_appearance(real_parent.icon, "[real_parent.base_icon_state]_on_flame", real_parent.layer, alpha = real_parent.alpha)

	// A green light that shows it's active
	var/mutable_appearance/light = mutable_appearance(real_parent.icon, "[real_parent.base_icon_state]_on_overlay", alpha = real_parent.alpha)
	light.color = "#00ff00"
	overlays += light
	overlays += emissive_appearance(real_parent.icon, "[real_parent.base_icon_state]_on_overlay", real_parent.layer, alpha = real_parent.alpha)


/datum/component/stove/proc/on_refresh_parts(obj/machinery/source)
	SIGNAL_HANDLER

	var/new_multiplier = 0
	for(var/datum/stock_part/micro_laser/part in source.component_parts)
		new_multiplier += (part.tier * 0.5)

	heat_coefficient = initial(heat_coefficient) * max(round(new_multiplier), 1)

/datum/component/stove/proc/add_container(obj/item/new_container, mob/user)
	var/obj/real_parent = parent
	real_parent.vis_contents += new_container
	new_container.vis_flags |= VIS_INHERIT_PLANE
	ADD_TRAIT(new_container, TRAIT_SKIP_BASIC_REACH_CHECK, REF(src))

	container = new_container
	container.pixel_x = container_x
	container.pixel_y = container_y

	RegisterSignal(container.reagents, COMSIG_REAGENTS_TEMP_CHANGE, PROC_REF(update_smoke_type))
	update_smoke_type()
	real_parent.update_appearance(UPDATE_OVERLAYS)

/datum/component/stove/proc/remove_container()
	var/obj/real_parent = parent
	container.vis_flags &= ~VIS_INHERIT_PLANE
	real_parent.vis_contents -= container
	REMOVE_TRAIT(container, TRAIT_SKIP_BASIC_REACH_CHECK, REF(src))

	UnregisterSignal(container.reagents, COMSIG_REAGENTS_TEMP_CHANGE)

	container.pixel_x = container.base_pixel_x
	container.pixel_y = container.base_pixel_y
	container = null

	update_smoke_type()
	real_parent.update_appearance(UPDATE_OVERLAYS)

/datum/component/stove/proc/update_smoke_type(datum/source, new_temp, old_temp)
	SIGNAL_HANDLER

	var/existing_temp = container?.reagents.chem_temp || 0
	if(existing_temp >= SOUP_BURN_TEMP)
		particle_type = /particles/smoke/steam/bad
	else if(existing_temp >= WATER_BOILING_POINT)
		particle_type = /particles/smoke/steam/mild
	else
		particle_type = null

	update_smoke()

/datum/component/stove/proc/update_smoke()
	if(on && container?.reagents.total_volume > 0)
		// Don't override existing particles, wasteful
		if(isnull(soup_smoke) || soup_smoke.particles.type != particle_type)
			QDEL_NULL(soup_smoke)
			if(isnull(particle_type))
				return
			soup_sound.start()
			// this gets badly murdered by sidemap
			soup_smoke = new(parent, particle_type)
			soup_smoke.set_particle_position(container_x, round(world.icon_size * 0.66), 0)
		return

	QDEL_NULL(soup_smoke)
	soup_sound?.stop()
