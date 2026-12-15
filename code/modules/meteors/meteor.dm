#define DEFAULT_METEOR_LIFETIME (3 MINUTES)

/obj/effect/meteor
	abstract_type = /obj/effect/meteor
	name = "\proper the concept of meteor"
	desc = "You should probably run instead of gawking at this."
	icon = 'icons/obj/meteor.dmi'
	icon_state = "small"
	density = TRUE
	anchored = TRUE
	pass_flags = PASSTABLE

	/// The resilience of our meteor
	var/hits = 4
	/// Level of ex_act to be called on hit.
	var/hitpwr = EXPLODE_HEAVY
	/// Should we shake people's screens on impact
	var/heavy = FALSE
	/// Sound to play when hitting something
	var/meteorsound = 'sound/effects/meteorimpact.ogg'
	/// Our starting z level, prevents infinite meteors
	var/z_original
	/// Used for determining which meteors are most interesting
	var/threat = 0

	/// Potential items to spawn when you die
	var/list/meteordrop = list(/obj/item/stack/ore/iron)
	/// How much stuff to spawn when you die
	var/dropamt = 2

	/// The thing we're moving towards, usually a turf
	var/atom/dest
	/// Lifetime in seconds
	var/lifetime = DEFAULT_METEOR_LIFETIME

	/// Used by Stray Meteor event to indicate meteor type (the type of sensor that "detected" it) in announcement
	var/signature = "motion"

CREATION_TEST_IGNORE_SUBTYPES(/obj/effect/meteor)

/obj/effect/meteor/Initialize(mapload, atom/target)
	. = ..()
	var/turf/our_turf = get_turf(src)
	z_original = our_turf?.z
	GLOB.meteor_list += src
	SSaugury.register_doom(src, threat)
	SpinAnimation()
	chase_target(target)

/obj/effect/meteor/Destroy(force)
	GLOB.meteor_list -= src
	var/datum/move_loop/moveloop = SSmove_manager.processing_on(src, SSmovement)
	if (!isnull(moveloop))
		UnregisterSignal(moveloop, COMSIG_MOVELOOP_STOP)
	return ..()

/obj/effect/meteor/examine(mob/user)
	. = ..()
	check_examine_award(user)

/obj/effect/meteor/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(tool.tool_behaviour != TOOL_MINING)
		return NONE
	make_debris()
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/obj/effect/meteor/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(QDELETED(src))
		return

	if(old_loc != loc)//If did move, ram the turf we get in
		var/turf/turf_we_hit = get_turf(loc)
		ram_turf(turf_we_hit)
		// randomly takes a 'hit' from ramming
		if(prob(10) && !ispassmeteorturf(turf_we_hit))
			get_hit()

	if((z_original && z != z_original) || loc == get_turf(dest))
		moved_off_z()

/obj/effect/meteor/Process_Spacemove(movement_dir = 0, continuous_move = FALSE)
	return TRUE //Keeps us from drifting for no reason

/obj/effect/meteor/Bump(atom/bumped_atom)
	. = ..()
	if(bumped_atom)
		ram_turf(get_turf(bumped_atom))
		playsound(src, meteorsound, 40, TRUE)
		get_hit()

/obj/effect/meteor/has_gravity(turf/gravity_turf)
	return FALSE

/obj/effect/meteor/proc/chase_target(atom/chasing, delay, home)
	if(!isatom(chasing))
		return
	var/datum/move_loop/new_loop = SSmove_manager.move_towards(src, chasing, delay, home, lifetime, SSmovement)
	if(new_loop)
		RegisterSignal(new_loop, COMSIG_MOVELOOP_STOP, PROC_REF(on_loop_stopped))

/obj/effect/meteor/proc/on_loop_stopped(datum/source)
	SIGNAL_HANDLER
	if(!length(move_packet?.existing_loops))
		qdel(src)

/// Deals with what happens when we stop moving, IE we die
/obj/effect/meteor/proc/moved_off_z()
	qdel(src)

/obj/effect/meteor/proc/ram_turf(turf/T)
	//first yell at mobs about them dying horribly
	for(var/mob/living/living_thing in T)
		living_thing.visible_message(span_warning("[src] slams into [living_thing]."), span_userdanger("[src] slams into you!."))

	//then, ram the turf
	switch(hitpwr)
		if(EXPLODE_DEVASTATE)
			SSexplosions.highturf += T
		if(EXPLODE_HEAVY)
			SSexplosions.medturf += T
		if(EXPLODE_LIGHT)
			SSexplosions.lowturf += T

//process getting 'hit' by colliding with a dense object
//or randomly when ramming turfs
/obj/effect/meteor/proc/get_hit()
	hits--
	if(hits <= 0)
		make_debris()
		meteor_effect()
		qdel(src)

/**
 * Spawns what this meteor drops
 */
/obj/effect/meteor/proc/make_debris()
	var/atom/drop_loc = drop_location()
	for(var/throws = 1 to dropamt)
		var/thing_to_spawn = pick(meteordrop)
		new thing_to_spawn(drop_loc)

/**
 * Called when this meteor hits something for the last time (vaguepost)
 */
/obj/effect/meteor/proc/meteor_effect()
	if(!heavy)
		return

	var/our_virtual_z = get_virtual_z_level()
	for(var/mob/player in GLOB.player_list)
		if(player.orbiting && SSaugury.watchers[player])
			continue
		if(player.get_virtual_z_level() != our_virtual_z)
			continue
		var/dist = get_dist(player.loc, src.loc)
		shake_camera(player, dist > 20 ? 2 : 4, dist > 20 ? 1 : 3)
		player.playsound_local(src.loc, meteorsound, 50, TRUE, falloff_exponent = 10)

/**
 * Used to check if someone who has examined a meteor will receive an award.
 *
 * Checks the criteria to receive the "examine a meteor" award.
 * Admin spawned meteors will not grant the user an achievement.
 *
 * Arguments:
 * * user - the person who will be receiving the examine award.
 */
/obj/effect/meteor/proc/check_examine_award(mob/user)
	if(!(flags_1 & ADMIN_SPAWNED_1) && isliving(user))
		user.client.give_award(/datum/award/achievement/misc/meteor_examine, user)

/**
 * Handles the meteor's interaction with meteor shields.
 *
 * Returns TRUE if the meteor should be destroyed. Overridable for custom shield interaction.
 * Return FALSE if a meteor's interaction with meteor shields should NOT destroy it.
 *
 * Arguments:
 * * defender - The meteor shield that is vaporizing us.
 */
/obj/effect/meteor/proc/shield_defense(obj/machinery/satellite/meteor_shield/defender)
	return TRUE

#undef DEFAULT_METEOR_LIFETIME
