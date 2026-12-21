#define STATUE_RELOCATE_BLINDS 4
#define STATUE_SHIELD_RANGE 4

// A mob which only moves when it isn't being watched by living beings.

/mob/living/simple_animal/hostile/statue
	name = "statue" // matches the name of the statue with the flesh-to-stone spell
	desc = "An incredibly lifelike marble carving. Its eyes seem to follow you.." // same as an ordinary statue with the added "eye following you" description
	icon = 'icons/obj/statue.dmi'
	icon_state = "human_male"
	icon_living = "human_male"
	icon_dead = "human_male"
	gender = NEUTER
	combat_mode = TRUE
	mob_biotypes = MOB_MINERAL | MOB_HUMANOID
	response_help_continuous = "touches"
	response_help_simple = "touch"
	response_disarm_continuous = "pushes"
	response_disarm_simple = "push"
	speed = -2.8
	maxHealth = 50000
	health = 50000
	healable = 0
	obj_damage = 100
	melee_damage = 70
	attack_verb_continuous = "claws"
	attack_verb_simple = "claw"
	attack_sound = 'sound/hallucinations/growl1.ogg'
	attack_vis_effect = ATTACK_EFFECT_CLAW
	atmos_requirements = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_tox" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	minbodytemp = 0
	faction = list(FACTION_STATUE)
	move_to_delay = 0 // Very fast
	animate_movement = NO_STEPS // Do not animate movement, you jump around as you're a scary statue.
	see_in_dark = 13
	lighting_alpha = LIGHTING_PLANE_ALPHA_MOSTLY_VISIBLE
	vision_range = 12
	aggro_vision_range = 12
	environment_smash = ENVIRONMENT_SMASH_NONE
	lose_patience_timeout = 0
	sight = SEE_SELF|SEE_MOBS|SEE_OBJS|SEE_TURFS
	move_resist = MOVE_FORCE_EXTREMELY_STRONG
	pull_force = MOVE_FORCE_EXTREMELY_STRONG
	hardattacks = TRUE
	discovery_points = TECHWEB_TIER_5_POINTS
	var/cannot_be_seen = 1
	var/datum/weakref/creator
	var/turf/observed_step
	var/standoff_started
	var/crossing_started
	var/list/camera_exposure = list()
	var/turf/blocked_step
	var/turf/avoid_step
	var/prying_airlock = FALSE
	var/stalled_since
	var/list/unreachable_targets = list()
	COOLDOWN_DECLARE(retry_target)
	COOLDOWN_DECLARE(stalking_pause)
	COOLDOWN_DECLARE(next_stalk)
	COOLDOWN_DECLARE(idle_relocation)
	COOLDOWN_DECLARE(observed_relocation)
	COOLDOWN_DECLARE(relocation_attempt)
	COOLDOWN_DECLARE(witness_cleanup)
	var/list/sightings = list()
	var/list/last_sighting = list()
	var/datum/weakref/ambush_target
	var/flicker_attack_pending = FALSE
	var/datum/weakref/blinded_target
	var/blinds_without_reaching = 0
	var/list/exposure = list()
	var/list/dread_progress = list()
	/// Retry relocation when observers, anchors or the action cooldown stop blocking it.
	var/escape_pending = FALSE
	var/list/haunting_exposure = list()
	var/list/pending_hauntings = list()

CREATION_TEST_IGNORE_SUBTYPES(/mob/living/simple_animal/hostile/statue)

/mob/living/simple_animal/hostile/statue/Initialize(mapload, mob/living/creator)
	. = ..()
	ADD_TRAIT(src, TRAIT_ASTAR_IGNORE_AIRLOCKS, INNATE_TRAIT)
	// Give spells
	var/datum/action/spell/aoe/flicker_lights/flicker = new(src)
	flicker.Grant(src)
	RegisterSignal(flicker, COMSIG_SPELL_POST_CAST, PROC_REF(on_lights_flickered))
	var/datum/action/spell/aoe/blindness/blind = new(src)
	blind.Grant(src)
	var/datum/action/spell/night_vision/night_vision = new(src)
	night_vision.Grant(src)
	var/datum/action/statue_relocate/relocate = new(src)
	relocate.Grant(src)
	COOLDOWN_START(src, idle_relocation, 3 MINUTES)
	// Set creator
	if(creator)
		src.creator = WEAKREF(creator)

/mob/living/simple_animal/hostile/statue/med_hud_set_health()
	return //we're a statue we're invincible

/mob/living/simple_animal/hostile/statue/med_hud_set_status()
	return //we're a statue we're invincible

// Cannot talk
/mob/living/simple_animal/hostile/statue/say(message, bubble_type, list/spans, sanitize, datum/language/language, ignore_spam, forced, filterproof, message_range, datum/saymode/saymode, list/message_mods)
	return

// Turn to dust when gibbed
/mob/living/simple_animal/hostile/statue/gib()
	dust()

/mob/living/simple_animal/hostile/statue/death(gibbed)
	. = ..()
	// dust() already calls death(TRUE) when invoked on a living statue.
	if(!gibbed)
		dust()

/mob/living/simple_animal/hostile/statue/dust_animation()
	visible_message(span_danger("[src] crumbles into a pile of dust under the excessive strain!"), span_userdanger("You crumble into a pile of dust under the excessive strain!"))
	playsound(src, 'sound/effects/break_stone.ogg', 75, TRUE)

/mob/living/simple_animal/hostile/statue/Life(delta_time = SSMOBS_DT, times_fired)
	. = ..()
	if(!.)
		return
	if(COOLDOWN_FINISHED(src, witness_cleanup))
		COOLDOWN_START(src, witness_cleanup, 1 MINUTES)
		prune_witness_history()
	var/list/witnesses = list()
	var/list/camviewers = list()
	if(isturf(loc))
		can_be_seen(loc, witnesses, camviewers)
	update_dread(witnesses, delta_time, camviewers)
	witnesses |= camviewers
	var/watched_here = length(witnesses)
	if(watched_here)
		COOLDOWN_START(src, observed_relocation, 45 SECONDS)
		if(!standoff_started)
			standoff_started = world.time
	else
		standoff_started = null
	var/turf/crossing_step
	if(!client && AIStatus != AI_OFF && target && observed_step && isturf(loc) && observed_step.z == z && get_dist(src, observed_step) <= 1)
		crossing_step = observed_step
		if(watched_here)
			camera_observers(crossing_step, camviewers)
		else if(can_be_seen(crossing_step, witnesses, camviewers))
			witnesses |= camviewers
		else
			crossing_step = null
	var/disrupted = update_camera_interference(camviewers, delta_time, crossing_step)
	var/multiplier = cooldown_multiplier(length(witnesses))
	for(var/datum/action/ability as anything in actions)
		if(istype(ability, /datum/action/spell/aoe/flicker_lights) || istype(ability, /datum/action/spell/aoe/blindness) || istype(ability, /datum/action/statue_relocate))
			ability.cooldown_time = initial(ability.cooldown_time) * multiplier
	if(client || AIStatus == AI_OFF)
		return
	if(escape_pending && !watched_here && AIStatus != AI_Z_OFF && isturf(loc) && try_escape())
		return
	if(disrupted && !target && !can_be_seen(loc) && !length(ListTargets()))
		var/datum/action/statue_relocate/escape = locate() in actions
		escape?.trigger()
		return
	if(watched_here)
		crossing_started = null
		if(world.time >= standoff_started + 135 SECONDS * multiplier)
			start_flicker_attack()
		return
	if(crossing_step)
		if(isnull(crossing_started))
			crossing_started = world.time
		if(world.time >= crossing_started + 135 SECONDS * multiplier)
			start_flicker_attack()
		return
	crossing_started = null
	observed_step = null
	if(!COOLDOWN_FINISHED(src, relocation_attempt))
		return
	var/in_closet = istype(loc, /obj/structure/closet)
	if(!in_closet)
		if(!isturf(loc) || AIStatus == AI_Z_OFF)
			return
		if(target)
			return
		if(observed_relocation)
			if(COOLDOWN_TIMELEFT(src, observed_relocation))
				return
		else if(!COOLDOWN_FINISHED(src, idle_relocation))
			return
	COOLDOWN_START(src, relocation_attempt, 5 SECONDS)
	if(!in_closet && length(ListTargets()))
		return
	var/datum/action/statue_relocate/relocate = locate() in actions
	relocate?.trigger()

/// Count each observer once, including pilots and remote camera users.
/mob/living/simple_animal/hostile/statue/proc/cooldown_multiplier(observer_count)
	if(observer_count >= 6)
		return 0.25
	if(observer_count >= 3)
		return 0.5
	if(observer_count == 2)
		return 0.75
	return 1

// Cameras can observe the statue, but the AI must follow it manually.
/mob/living/simple_animal/hostile/statue/can_track(mob/living/user)
	return FALSE

/mob/living/simple_animal/hostile/statue/proc/can_be_seen(turf/destination, list/witnesses, list/camviewers)
	if(!cannot_be_seen)
		return FALSE
	// Check for darkness
	var/turf/T = get_turf(loc)
	var/dark = T && destination && T.lighting_object && T.get_lumcount() < 0.1 && destination.get_lumcount() < 0.1
	if(T == destination)
		destination = null

	if(find_observer(src, witnesses, dark, camviewers))
		return TRUE
	if(destination && find_observer(destination, witnesses, dark, camviewers))
		return TRUE
	return length(witnesses) > 0 || length(camviewers) > 0

/// Checks for observers at a location.
/mob/living/simple_animal/hostile/statue/proc/find_observer(atom/check, list/witnesses, dark = FALSE, list/camviewers)
	var/view_range = getexpandedview(world.view, 1, 1)
	var/list/observers = check == src ? oviewers(view_range, src) : viewers(view_range, check) - src
	for(var/mob/living/M in observers)
		if(dark && !issilicon(M) && !(M.mob_biotypes & MOB_ROBOTIC))
			continue
		if(istype(M.client?.eye, /mob/camera/ai_eye))
			continue
		if(M.client && CanAttack(M) && !M.is_blind())
			if(isnull(witnesses))
				return M
			witnesses |= M
	var/mob/remote = camera_observers(get_turf(check), camviewers || witnesses)
	if(remote || dark)
		return remote
	for(var/obj/vehicle/sealed/mecha/M in view(view_range, check))
		for(var/mob/living/mechamob in M.occupants)
			if(!IS_WEAKREF_OF(mechamob, creator) && mechamob.client && mechamob.stat == CONSCIOUS && !mechamob.is_blind())
				if(isnull(witnesses))
					return mechamob
				witnesses |= mechamob

/// Checks active camera views.
/mob/living/simple_animal/hostile/statue/proc/camera_observers(turf/place, list/witnesses, disrupt = FALSE, list/affected)
	if(!place)
		return
	var/turf_virtual_z = place.get_virtual_z_level()
	for(var/mob/camera/ai_eye/eye as anything in GLOB.ai_eyes)
		if(eye.get_virtual_z_level() != turf_virtual_z || !eye.use_static)
			continue
		var/client/viewer = eye.GetViewerClient()
		var/mob/living/L = viewer?.mob
		if(affected && !(L in affected))
			continue
		if(!istype(L) || L == src || IS_WEAKREF_OF(L, creator) || L.stat != CONSCIOUS || L.is_blind())
			continue
		if(istype(eye, /mob/camera/ai_eye/pic_in_pic))
			var/mob/living/silicon/ai/ai = L
			if(!istype(ai) || !ai.multicam_on || !(eye in ai.all_eyes))
				continue
		else if(viewer.eye != eye)
			continue
		if(!(place in eye.get_visible_turfs()) || !GLOB.cameranet?.checkTurfVis(place))
			continue
		if(isnull(witnesses))
			return L
		witnesses |= L
	for(var/atom/movable/screen/map_view/camera/feed as anything in GLOB.active_camera_feeds)
		if(!(place in feed.vis_contents))
			continue
		for(var/datum/weakref/client_ref as anything in feed.viewers_to_huds)
			var/client/viewer = client_ref.resolve()
			if(!viewer || (client_ref in feed.interrupted_viewers) || !(feed in viewer.screen))
				continue
			var/mob/living/L = viewer.mob
			if(affected && !(L in affected))
				continue
			if(!istype(L) || L == src || IS_WEAKREF_OF(L, creator) || L.stat != CONSCIOUS || L.is_blind())
				continue
			if(isnull(witnesses))
				return L
			if(disrupt)
				LAZYADD(feed.interrupted_viewers, client_ref)
				viewer.screen -= feed
				addtimer(CALLBACK(feed, TYPE_PROC_REF(/atom/movable/screen/map_view/camera, restore_statue_feed), client_ref), 8 SECONDS)
				to_chat(L, span_warning("The camera feed cuts out."))
			else
				witnesses |= L

/// Tracks camera interference.
/mob/living/simple_animal/hostile/statue/proc/update_camera_interference(list/camviewers, delta_time, turf/crossing_step)
	var/list/current = list()
	var/list/overloaded = list()
	for(var/mob/living/L as anything in camviewers)
		var/datum/weakref/viewer_ref = WEAKREF(L)
		if(!viewer_ref)
			continue
		var/previous = camera_exposure[viewer_ref] || 0
		var/elapsed = previous + delta_time
		if(elapsed >= 50)
			overloaded += L
			continue
		current[viewer_ref] = elapsed
		if(previous < 10 && elapsed >= 10)
			to_chat(L, span_notice("A few pixels flicker along the statue's outline."))
		if(previous < 20 && elapsed >= 20)
			to_chat(L, span_warning("Motion detected. The last two frames are identical."))
			L.playsound_local(get_turf(L), 'sound/machines/scanbuzz.ogg', 30, TRUE)
		if(previous < 35 && elapsed >= 35)
			to_chat(L, span_boldwarning("Visual buffer overflow. Every frame contains the same marble face."))
			L.playsound_local(get_turf(L), 'sound/machines/scanbuzz.ogg', 50, TRUE)
	camera_exposure = current
	if(!length(overloaded))
		return FALSE
	var/list/eyes = list()
	camera_observers(get_turf(src), eyes, disrupt = TRUE, affected = overloaded)
	if(crossing_step)
		camera_observers(crossing_step, eyes, disrupt = TRUE, affected = overloaded)
	for(var/mob/living/L as anything in eyes)
		L.apply_status_effect(/datum/status_effect/statue_interference)
	return TRUE

/// Restores an interrupted camera feed.
/atom/movable/screen/map_view/camera/proc/restore_statue_feed(datum/weakref/client_ref)
	LAZYREMOVE(interrupted_viewers, client_ref)
	var/client/viewer = client_ref.resolve()
	if(viewer && (client_ref in viewers_to_huds) && (src in viewer.screen_maps[assigned_map]))
		viewer.screen |= src

/datum/status_effect/statue_interference
	id = "statue_interference"
	duration = 8 SECONDS
	tick_interval = STATUS_EFFECT_NO_TICK
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null

/datum/status_effect/statue_interference/on_apply()
	owner.become_blind_with_overlay(id, /atom/movable/screen/fullscreen/flash/static)
	to_chat(owner, span_warning("Optical signal lost. Attempting to resynchronize..."))
	return TRUE

/datum/status_effect/statue_interference/on_remove()
	owner.cure_blind(id)
	return ..()

// Target selection
/mob/living/simple_animal/hostile/statue/CanAttack(atom/the_target)
	if(IS_WEAKREF_OF(the_target, creator))
		return FALSE
	if(istype(the_target, /obj/machinery/bluespace_anchor) || istype(the_target, /obj/machinery/power/shieldwallgen))
		var/obj/machinery/device = the_target
		return !QDELETED(device) && device.anchored
	if(isliving(the_target))
		var/mob/living/L = the_target
		if(!L.client && !L.ckey)
			return 0
	return ..()

/mob/living/simple_animal/hostile/statue/ListTargets()
	if(client)
		return ..() - creator?.resolve()
	var/list/containment = containment_targets()
	if(length(containment))
		return containment
	. = list()
	for(var/atom/movable/candidate in range(vision_range, src))
		if((isliving(candidate) || ismecha(candidate)) && isturf(candidate.loc) && candidate != src && CanAttack(candidate))
			. += candidate
	if(target && !ismachinery(target) && isturf(loc) && isturf(target.loc) && target.z == z && get_dist(src, target) <= 2 * vision_range && CanAttack(target))
		. |= target
	if(length(unreachable_targets))
		if(COOLDOWN_FINISHED(src, retry_target))
			unreachable_targets.Cut()
		else
			for(var/datum/weakref/target_ref as anything in unreachable_targets)
				. -= target_ref.resolve()

/mob/living/simple_animal/hostile/statue/ListTargetsLazy(_Z)
	return ListTargets()

/mob/living/simple_animal/hostile/statue/PickTarget(list/Targets)
	if(client)
		return ..()
	var/atom/closest
	var/closest_distance = INFINITY
	for(var/atom/candidate as anything in Targets)
		if(IS_WEAKREF_OF(candidate, creator))
			continue
		var/distance = get_dist(src, candidate)
		if(distance < closest_distance || (distance == closest_distance && candidate == target))
			closest = candidate
			closest_distance = distance
	return closest

/mob/living/simple_animal/hostile/statue/GiveTarget(atom/new_target)
	if(new_target != target || (!new_target && approaching_target))
		ambush_target = null
		COOLDOWN_RESET(src, stalking_pause)
		if(new_target && !IS_WEAKREF_OF(new_target, blinded_target))
			reset_blind_count()
		if(!new_target && !(WEAKREF(target) in unreachable_targets))
			reset_blind_count()
			COOLDOWN_START(src, idle_relocation, 3 MINUTES)
			if(observed_relocation)
				COOLDOWN_START(src, observed_relocation, 45 SECONDS)
		stalled_since = world.time
		blocked_step = null
		avoid_step = null
		observed_step = null
		crossing_started = null
	return ..()

/mob/living/simple_animal/hostile/statue/proc/reset_blind_count()
	blinded_target = null
	blinds_without_reaching = 0

/// Only pursue anchors covering this tile. Re-evaluate overlapping fields after each strike.
/mob/living/simple_animal/hostile/statue/proc/covering_anchors()
	var/list/anchors = list()
	for(var/obj/machinery/bluespace_anchor/anchor as anything in GLOB.active_bluespace_anchors)
		if(anchor.z == z && get_dist(src, anchor) <= anchor.range && anchor.get_virtual_z_level() == get_virtual_z_level() && anchor.power_cell?.charge >= anchor.power_usage_per_teleport)
			anchors += anchor
	return anchors

/mob/living/simple_animal/hostile/statue/proc/containment_targets()
	if(!isturf(loc))
		return
	var/list/threats = covering_anchors()
	if(!length(threats))
		for(var/obj/machinery/power/shieldwallgen/generator in range(STATUE_SHIELD_RANGE, src))
			if(generator.anchored && !istype(generator, /obj/machinery/power/shieldwallgen/atmos))
				threats += generator
		if(length(threats) < 2)
			return
	if(length(threats) > 1 && !COOLDOWN_FINISHED(src, retry_target))
		for(var/datum/weakref/blocked as anything in unreachable_targets)
			if(length(threats) == 1)
				break
			threats -= blocked.resolve()
	return threats

/// Keep the request until a normal relocation succeeds, even if the AI goes idle.
/mob/living/simple_animal/hostile/statue/proc/try_escape()
	if(!COOLDOWN_FINISHED(src, relocation_attempt) || length(covering_anchors()))
		return FALSE
	var/datum/action/statue_relocate/escape = locate() in actions
	if(!escape?.is_available() || can_be_seen(loc))
		return FALSE
	COOLDOWN_START(src, relocation_attempt, 5 SECONDS)
	var/turf/origin = loc
	escape.trigger()
	return loc != origin

/mob/living/simple_animal/hostile/statue/handle_automated_action()
	if(!client && (AIStatus == AI_ON || AIStatus == AI_IDLE) && escape_pending && isturf(loc) && try_escape())
		return TRUE
	return ..()

// Movement and airlocks
/mob/living/simple_animal/hostile/statue/MoveToTarget(list/possible_targets)
	if(client || !isturf(loc))
		return ..()
	var/atom/prey = PickTarget(possible_targets)
	if(istype(prey, /obj/machinery/bluespace_anchor))
		escape_pending = TRUE
	else if(istype(prey, /obj/machinery/power/shieldwallgen) && !escape_pending)
		escape_pending = TRUE
		if(try_escape())
			return TRUE
	if(prey != target)
		LoseTarget()
		GiveTarget(prey)
	if(!target)
		return ..()
	if(prying_airlock)
		return TRUE
	if(target.Adjacent(src))
		reset_blind_count()
		stalled_since = world.time
	else if(observed_step || can_be_seen(get_turf(src)))
		stalled_since = world.time
	else if(!COOLDOWN_FINISHED(src, stalking_pause))
		stalled_since = world.time
		stop_automated_movement = TRUE
		SSmove_manager.stop_looping(src)
		return TRUE
	else if(world.time >= stalled_since + 6 SECONDS)
		escape_pending = TRUE
		if(ismachinery(target))
			// Pathfinding cannot cross barricades. Strike the obstruction directly.
			var/turf/barrier = blocked_step || get_step_towards(src, target)
			if(barrier?.density && barrier.Adjacent(src) && barrier.attack_animal(src))
				return TRUE
			for(var/obj/obstacle in barrier)
				if(obstacle.density && (isstructure(obstacle) || ismachinery(obstacle)) && obstacle.Adjacent(src) && obstacle.attack_animal(src))
					return TRUE
			if(length(possible_targets) > 1)
				unreachable_targets |= WEAKREF(target)
				COOLDOWN_START(src, retry_target, 10 SECONDS)
			SSmove_manager.stop_looping(src)
			step_away(src, target)
			return TRUE
		unreachable_targets |= WEAKREF(target)
		COOLDOWN_START(src, retry_target, 10 SECONDS)
		possible_targets -= target
		LoseTarget()
		return FALSE
	else if(blocked_step && world.time >= stalled_since + 2 SECONDS)
		var/obj/machinery/door/airlock/door = locate() in blocked_step
		if(can_pry(door, target))
			pry_airlock(door, target)
			return TRUE
		avoid_step = blocked_step
	return ..()

/mob/living/simple_animal/hostile/statue/Goto(atom/goal, delay, minimum_distance)
	if(client || goal != target)
		return ..()
	if(prevent_goto_movement)
		return FALSE
	if(goal.Adjacent(src) || can_be_seen(get_turf(src)))
		SSmove_manager.stop_looping(src)
		return TRUE
	approaching_target = TRUE
	SSmove_manager.jps_move(
		moving = src,
		chasing = goal,
		delay = max(delay, world.tick_lag),
		repath_delay = 0.5 SECONDS,
		max_path_length = 3 * vision_range,
		minimum_distance = minimum_distance,
		access = get_access(),
		avoid = avoid_step,
		skip_first = TRUE,
		flags = MOVEMENT_LOOP_IGNORE_GLIDE,
	)
	return TRUE

/mob/living/simple_animal/hostile/statue/Move(turf/NewLoc)
	if(!client && target && !COOLDOWN_FINISHED(src, stalking_pause))
		return FALSE
	if(can_be_seen(NewLoc))
		var/obj/machinery/door/airlock/door = locate() in NewLoc
		if(door?.density && Adjacent(door) && !can_be_seen(get_turf(src)))
			crossing_started = null
			observed_step = null
			if(!client && target)
				blocked_step = NewLoc
			INVOKE_ASYNC(door, TYPE_PROC_REF(/atom, Bumped), src)
			return FALSE
		if(client)
			to_chat(src, span_warning("You cannot move, there are eyes on you!"))
		else if(target && observed_step != NewLoc)
			crossing_started = null
			observed_step = NewLoc
		return 0
	crossing_started = null
	observed_step = null
	. = ..()
	if(client || !target)
		return
	if(.)
		stalled_since = world.time
		blocked_step = null
		if(!ambush_target?.resolve() && isliving(target) && get_dist(src, target) == 3 && COOLDOWN_FINISHED(src, next_stalk))
			COOLDOWN_START(src, next_stalk, 45 SECONDS)
			if(prob(35))
				COOLDOWN_START(src, stalking_pause, rand(2, 4) SECONDS)
	else
		blocked_step = NewLoc

/mob/living/simple_animal/hostile/statue/face_atom()
	if(!can_be_seen(get_turf(loc)))
		..()

/mob/living/simple_animal/hostile/statue/proc/can_pry(obj/machinery/door/airlock/door, atom/prey = null)
	if(isnull(prey))
		if(!client)
			return FALSE
	else if(client || AIStatus != AI_ON || target != prey || QDELETED(prey))
		return FALSE
	if(QDELETED(door) || !door.density || door.operating || door.locked || door.welded || door.protected_door)
		return FALSE
	return Adjacent(door) && !can_be_seen(get_turf(src))

/mob/living/simple_animal/hostile/statue/proc/pry_airlock(obj/machinery/door/airlock/door, atom/prey = null)
	set waitfor = FALSE
	prying_airlock = TRUE
	if(!client)
		SSmove_manager.stop_looping(src)
	visible_message(span_warning("[src] wedges its fingers between the panels of [door]."))
	playsound(door, 'sound/machines/airlock_alien_prying.ogg', 75, TRUE)
	var/delay = door.hasPower() ? 5 SECONDS : 0.5 SECONDS
	if(do_after(src, delay, door, extra_checks = CALLBACK(src, PROC_REF(can_pry), door, prey)) && can_pry(door, prey))
		INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door/airlock, open), 2)
	prying_airlock = FALSE
	blocked_step = null
	stalled_since = world.time

/datum/action/statue_relocate
	name = "Relocate"
	desc = "Disappear to a random unseen floor on this level. You can even escape a locker! Does not work if you're actively being watched."
	button_icon = 'icons/hud/actions/actions_spells.dmi'
	button_icon_state = "teleport"
	check_flags = AB_CHECK_CONSCIOUS
	cooldown_time = 80 SECONDS

/datum/action/statue_relocate/on_activate(mob/user, atom/target, trigger_flags)
	relocate()

/// A forming hard shield would destroy the statue. Displace it even under observation.
/datum/action/statue_relocate/proc/relocate(emergency = FALSE)
	var/mob/living/simple_animal/hostile/statue/statue = owner
	if(!istype(statue))
		return
	var/turf/origin = get_turf(statue)
	var/obj/structure/closet/locker = statue.loc
	var/inside_locker = istype(locker) && !locker.opened
	if(!origin || (!inside_locker && !isturf(statue.loc)))
		return
	if(!emergency && !inside_locker && statue.can_be_seen(origin))
		to_chat(statue, span_warning("You cannot relocate, there are eyes on you!"))
		return
	// Only a lethal field can bypass anchors. Area restrictions still apply.
	var/channel = emergency ? TELEPORT_CHANNEL_FREE : TELEPORT_CHANNEL_MAGIC_SELF
	for(var/attempt in 1 to 5)
		var/turf/destination = find_safe_turf(origin.z, extended_safety_checks = TRUE, dense_atoms = FALSE)
		if(!destination)
			break
		if(destination.get_virtual_z_level() != origin.get_virtual_z_level() || get_dist(origin, destination) <= statue.vision_range)
			continue
		if(!emergency && statue.cannot_be_seen && statue.find_observer(destination, dark = destination.lighting_object && destination.get_lumcount() < 0.1))
			continue
		if(!do_teleport(statue, destination, channel = channel))
			if(emergency)
				continue
			break
		var/datum/weakref/abandoned_target
		if(!statue.client && statue.blinds_without_reaching >= STATUE_RELOCATE_BLINDS)
			abandoned_target = statue.blinded_target
		statue.LoseTarget()
		statue.escape_pending = FALSE
		statue.flicker_attack_pending = FALSE
		statue.reset_blind_count()
		statue.unreachable_targets.Cut()
		COOLDOWN_RESET(statue, observed_relocation)
		statue.standoff_started = null
		start_cooldown()
		statue.update_dread(list(), 0)
		statue.camera_exposure.Cut()
		COOLDOWN_START(statue, idle_relocation, 3 MINUTES)
		if(abandoned_target)
			statue.unreachable_targets |= abandoned_target
			COOLDOWN_START(statue, retry_target, 10 SECONDS)
			statue.FindTarget()
		if(emergency)
			statue.adjustHealth(statue.maxHealth * 0.25)
		return TRUE
	to_chat(statue, span_warning("You fail to find a way out."))
	return FALSE

/mob/living/simple_animal/hostile/statue/resolve_unarmed_attack(atom/attack_target, list/modifiers)
	if(QDELETED(attack_target) || IS_WEAKREF_OF(attack_target, creator))
		return
	if(client && istype(attack_target, /obj/machinery/door/airlock) && can_pry(attack_target))
		if(!prying_airlock)
			pry_airlock(attack_target)
		return
	add_target(attack_target)
	AttackingTarget(attack_target)
	if(target == attack_target)
		add_target(null)

/mob/living/simple_animal/hostile/statue/AttackingTarget(atom/attacked_target)
	if(!target || IS_WEAKREF_OF(target, creator) || attacked_target != target)
		return FALSE
	if(can_be_seen(get_turf(loc)))
		if(client)
			to_chat(src, span_warning("You cannot attack, there are eyes on you!"))
		return FALSE
	. = ..()
	if(. && flicker_attack_pending)
		flicker_attack_pending = FALSE
		ambush_target = null

/// Checks whether the target is alone.
/mob/living/simple_animal/hostile/statue/proc/can_ambush(mob/living/prey, require_sight)
	if(client || AIStatus != AI_ON || stat || !isturf(loc) || QDELETED(prey) || prey != target || IS_WEAKREF_OF(prey, creator))
		return FALSE
	if(!prey.client || !isturf(prey.loc) || prey.z != z || !CanAttack(prey) || get_dist(src, prey) > vision_range)
		return FALSE
	var/list/watchers = list()
	can_be_seen(loc, watchers)
	if(require_sight && !(prey in watchers))
		return FALSE
	watchers -= prey
	if(length(watchers))
		return FALSE
	for(var/mob/living/other in orange(7, prey))
		if(other != prey && other.client && other.stat == CONSCIOUS)
			return FALSE
	return TRUE

/mob/living/simple_animal/hostile/statue/proc/warn_ambush(mob/living/prey)
	var/datum/action/spell/aoe/blindness/blind = locate() in actions
	var/datum/action/spell/aoe/flicker_lights/flicker = locate() in actions
	if(ambush_target?.resolve() || !can_ambush(prey, TRUE) || !blind?.is_available() || !flicker?.is_available() || !length(flicker.get_things_to_cast_on(src)))
		return
	ambush_target = WEAKREF(prey)
	to_chat(prey, span_boldwarning("You recognize the chip in its cheek. This time, its fingers are spread wide. You hear stone strain against stone."))
	addtimer(CALLBACK(src, PROC_REF(begin_ambush), ambush_target), 4 SECONDS)

/mob/living/simple_animal/hostile/statue/proc/begin_ambush(datum/weakref/prey_ref)
	if(ambush_target != prey_ref)
		return
	var/mob/living/prey = prey_ref.resolve()
	var/datum/action/spell/aoe/blindness/blind = locate() in actions
	if(!can_ambush(prey, TRUE) || !blind?.is_available())
		ambush_target = null
		return
	COOLDOWN_RESET(src, stalking_pause)
	start_flicker_attack()
	if(!flicker_attack_pending)
		ambush_target = null

/mob/living/simple_animal/hostile/statue/proc/advance_ambush(datum/weakref/prey_ref)
	if(ambush_target != prey_ref)
		return
	var/mob/living/prey = prey_ref.resolve()
	if(can_ambush(prey, FALSE) && Process_Spacemove(0))
		Goto(prey, move_to_delay, minimum_distance)

/mob/living/simple_animal/hostile/statue/proc/start_flicker_attack()
	var/datum/action/spell/aoe/flicker_lights/flicker = locate() in actions
	if(!flicker?.is_available() || flicker_attack_pending)
		return
	if(length(flicker.get_things_to_cast_on(src)))
		flicker.trigger()
	else if(escape_pending || ismecha(target))
		flicker_attack_pending = TRUE
		finish_flicker_attack(FALSE)

/// Schedules the AI's follow-up attack.
/mob/living/simple_animal/hostile/statue/proc/on_lights_flickered(datum/action/spell/source)
	SIGNAL_HANDLER
	if(!client && AIStatus != AI_OFF)
		flicker_attack_pending = TRUE
		if(ambush_target)
			addtimer(CALLBACK(src, PROC_REF(advance_ambush), ambush_target), 0.5 SECONDS)
		addtimer(CALLBACK(src, PROC_REF(finish_flicker_attack), !!ambush_target), 8 SECONDS)

/mob/living/simple_animal/hostile/statue/proc/finish_flicker_attack(ambushing)
	if(!flicker_attack_pending)
		return
	flicker_attack_pending = FALSE
	var/mob/living/prey = ambush_target?.resolve()
	ambush_target = null
	if(client || AIStatus == AI_OFF || stat || !isturf(loc))
		return
	if(ambushing && !can_ambush(prey, FALSE))
		return
	if(!can_be_seen(observed_step || loc))
		return
	var/datum/action/spell/aoe/blindness/blind = locate() in actions
	if(!blind?.is_available())
		return
	var/mob/living/victim = target
	var/count_blind = isliving(victim) && !victim.Adjacent(src) && !victim.is_blind()
	blind.trigger()
	observed_step = null
	if(escape_pending || ismecha(target))
		escape_pending = TRUE
		try_escape()
		return
	if(target)
		if(!count_blind || victim != target || !victim.is_blind())
			return
		blinded_target = WEAKREF(victim)
		blinds_without_reaching++
		if(blinds_without_reaching < STATUE_RELOCATE_BLINDS)
			return
	else if(length(ListTargets()))
		return
	var/datum/action/statue_relocate/escape = locate() in actions
	escape?.trigger()

#undef STATUE_RELOCATE_BLINDS
#undef STATUE_SHIELD_RANGE

/datum/action/spell/aoe/flicker_lights
	name = "Flicker Lights"
	desc = "You will trigger a large amount of lights around you to flicker."
	cooldown_time = 45 SECONDS
	spell_requirements = NONE
	aoe_radius = 14

/datum/action/spell/aoe/flicker_lights/get_things_to_cast_on(atom/center)
	var/list/things = list()
	for(var/obj/machinery/light/nearby_light in range(aoe_radius, center))
		if(!nearby_light.on || nearby_light.flickering)
			continue
		things += nearby_light
	return things

/datum/action/spell/aoe/flicker_lights/cast_on_thing_in_aoe(obj/machinery/light/victim, atom/caster)
	victim.flicker()

/datum/action/spell/aoe/blindness
	name = "Blindness"
	desc = "Blind nearby prey and interrupt watching cameras and optical sensors for eight seconds."
	cooldown_time = 1 MINUTES
	spell_requirements = NONE
	aoe_radius = 14

/datum/action/spell/aoe/blindness/on_cast(mob/user, atom/target)
	user.visible_message(span_danger("The fine details of [user]'s carving seem to shift out of focus."))
	return ..()

/datum/action/spell/aoe/blindness/get_things_to_cast_on(atom/center)
	var/list/things = list()
	var/mob/living/simple_animal/hostile/statue/statue = owner
	var/datum/weakref/creator_ref
	if(istype(statue))
		creator_ref = statue.creator
		statue.camera_observers(get_turf(statue), things, disrupt = TRUE)
		if(statue.observed_step)
			statue.camera_observers(statue.observed_step, things, disrupt = TRUE)
	for(var/mob/living/nearby_mob in range(aoe_radius, center))
		if(nearby_mob == owner || nearby_mob == center || IS_WEAKREF_OF(nearby_mob, creator_ref))
			continue
		things |= nearby_mob
	for(var/obj/vehicle/sealed/mecha/mech in range(aoe_radius, center))
		for(var/mob/living/pilot in mech.occupants)
			if(pilot != owner && !IS_WEAKREF_OF(pilot, creator_ref))
				things |= pilot
	return things

/datum/action/spell/aoe/blindness/cast_on_thing_in_aoe(mob/living/victim, atom/caster)
	if(issilicon(victim) || (victim.mob_biotypes & MOB_ROBOTIC) || istype(victim.client?.eye, /mob/camera/ai_eye/remote))
		victim.apply_status_effect(/datum/status_effect/statue_interference)
		return
	to_chat(victim, span_warning("You've stared too long trying to make out every tiny chisel mark in the marble. Your eyes itch and sting, then everything goes dark!"))
	victim.adjust_temp_blindness(8 SECONDS)

/mob/living/simple_animal/hostile/statue/proc/prune_witness_history()
	for(var/datum/weakref/witness_ref as anything in (sightings | last_sighting | haunting_exposure))
		if(witness_ref.resolve())
			continue
		sightings -= witness_ref
		last_sighting -= witness_ref
		haunting_exposure -= witness_ref

/// Tracks dread and exposure.
/mob/living/simple_animal/hostile/statue/proc/update_dread(list/witnesses, delta_time, list/camviewers)
	var/list/current = list()
	for(var/mob/living/witness in witnesses)
		if(witness.stat != CONSCIOUS || !(iscarbon(witness) || issilicon(witness) || (witness.mob_biotypes & MOB_ROBOTIC)))
			continue
		var/datum/weakref/witness_ref = WEAKREF(witness)
		if(!witness_ref)
			continue
		current[witness_ref] = (exposure[witness_ref] || 0) + delta_time
		haunting_exposure[witness_ref] = (haunting_exposure[witness_ref] || 0) + delta_time
		if(haunting_exposure[witness_ref] >= 60)
			pending_hauntings[witness_ref] = world.time
		if(!client && AIStatus != AI_OFF && exposure[witness_ref] < 5 && current[witness_ref] >= 5)
			if(!last_sighting[witness_ref] || world.time - (current[witness_ref] SECONDS) >= last_sighting[witness_ref] + 15 SECONDS)
				sightings[witness_ref] = (sightings[witness_ref] || 0) + 1
				if(sightings[witness_ref] >= 3 && length(witnesses) == 1 && !length(camviewers) && prob(25))
					warn_ambush(witness)
	var/multiplier = cooldown_multiplier(length(witnesses | (camviewers || list())))
	var/list/progress = list()
	for(var/datum/weakref/witness_ref as anything in current)
		var/mob/living/witness = witness_ref.resolve()
		if(!witness)
			continue
		var/synthetic = issilicon(witness) || (witness.mob_biotypes & MOB_ROBOTIC)
		var/previous = dread_progress[witness_ref] || 0
		var/elapsed = max(previous, current[witness_ref] / multiplier)
		progress[witness_ref] = elapsed
		if(previous < 15 && elapsed >= 15)
			to_chat(witness, span_notice(synthetic ? "A few pixels flicker along the statue's outline." : "A bead of cold sweat creeps down your neck."))
		if(previous < 45 && elapsed >= 45)
			to_chat(witness, span_warning(synthetic ? "Motion detected. The last two frames are identical." : "Your eyes sting. Was its head always tilted like that?"))
			play_dread_pulse(witness, synthetic, 30)
		if(elapsed >= 90)
			if(previous < 90)
				to_chat(witness, span_boldwarning(synthetic ? "Visual buffer overflow. Every frame contains the same marble face." : "Your pulse is pounding in your ears. You can't remember the last time you took a breath."))
			if(previous < 90 || round(current[witness_ref] / 15) != round(exposure[witness_ref] / 15))
				play_dread_pulse(witness, synthetic, 50)
				if(!synthetic)
					SEND_SIGNAL(witness, COMSIG_ADD_MOOD_EVENT, "statue_dread", /datum/mood_event/statue_dread)
	for(var/datum/weakref/survivor_ref as anything in exposure)
		var/mob/living/survivor = survivor_ref.resolve()
		if(!survivor || survivor_ref == creator || !survivor.client || survivor.stat != CONSCIOUS || current[survivor_ref])
			continue
		last_sighting[survivor_ref] = world.time
	exposure = current
	dread_progress = progress
	check_pending_hauntings(camviewers)

/mob/living/simple_animal/hostile/statue/proc/play_dread_pulse(mob/living/witness, synthetic, volume)
	if(!witness.client)
		return
	var/pulse = synthetic ? 'sound/machines/scanbuzz.ogg' : 'sound/effects/heart_beat.ogg'
	for(var/sound/playing in witness.client.SoundQuery())
		if(playing.file == pulse || "[playing.file]" == "[pulse]")
			return
	witness.playsound_local(get_turf(witness), pulse, volume, FALSE)

/datum/mood_event/statue_dread
	description = span_warning("Every time I close my eyes, I see that marble face a little closer.")
	mood_change = -5
	timeout = 20 SECONDS

/mob/living/simple_animal/hostile/statue/proc/check_pending_hauntings(list/camviewers)
	for(var/datum/weakref/witness_ref as anything in pending_hauntings)
		var/mob/living/witness = witness_ref.resolve()
		if(!witness || witness_ref == creator || witness.stat == DEAD)
			pending_hauntings -= witness_ref
			continue
		if(exposure[witness_ref] || (witness in camviewers))
			pending_hauntings[witness_ref] = world.time
			continue
		if(witness.stat != CONSCIOUS || world.time <= pending_hauntings[witness_ref] + 1 MINUTES)
			continue
		pending_hauntings -= witness_ref
		trigger_haunting(witness, witness_ref)

/// Starts or intensifies a haunting.
/mob/living/simple_animal/hostile/statue/proc/trigger_haunting(mob/living/witness, datum/weakref/witness_ref)
	var/datum/status_effect/statue_haunting/haunting = witness.has_status_effect(/datum/status_effect/statue_haunting)
	var/prolonged = haunting_exposure[witness_ref] >= 120
	if(haunting)
		if(haunting.prolonged_exposure || haunting.source_statue?.resolve() != src)
			return
		prolonged = TRUE
	else
		haunting = witness.apply_status_effect(/datum/status_effect/statue_haunting, src)
		if(!haunting)
			return
	if(prolonged)
		haunting.prolonged_exposure = TRUE
		haunting.duration = 6 MINUTES
		haunting.delayed_scare()
	else
		haunting.apply_unease()
	haunting_exposure -= witness_ref
	if(issilicon(witness) || (witness.mob_biotypes & MOB_ROBOTIC))
		to_chat(witness, span_warning("Rear sensors report movement. The signal matches the statue in your visual logs."))
	else
		to_chat(witness, span_warning("It's been a while since you saw the statue. Why does it feel like it's standing right behind you?"))

/datum/status_effect/statue_haunting
	id = "statue_haunting"
	alert_type = null
	duration = 3 MINUTES
	tick_interval = 2 SECONDS
	var/prolonged_exposure
	var/datum/weakref/source_statue
	var/echoes = 0
	COOLDOWN_DECLARE(next_echo)
	var/last_was_flicker = FALSE

/datum/status_effect/statue_haunting/on_creation(mob/living/new_owner, mob/living/simple_animal/hostile/statue/statue)
	source_statue = WEAKREF(statue)
	COOLDOWN_START(src, next_echo, 8 SECONDS)
	return ..()

/datum/status_effect/statue_haunting/tick(seconds_between_ticks)
	if(!owner.client || owner.stat != CONSCIOUS)
		qdel(src)
		return
	if(COOLDOWN_TIMELEFT(src, next_echo))
		return
	echoes++
	if(echoes > 3)
		COOLDOWN_START(src, next_echo, (prolonged_exposure ? rand(30, 55) : rand(55, 80)) SECONDS)
		delayed_scare()
		return
	COOLDOWN_START(src, next_echo, (echoes == 3 ? rand(45, 80) : 8) SECONDS)
	var/turf/behind = get_ranged_target_turf(owner, turn(owner.dir, 180), 4 - echoes)
	if(!behind)
		return
	if(echoes == 2)
		owner.playsound_local(behind, 'sound/effects/stonedoor_openclose.ogg', 20, TRUE)
	else
		owner.playsound_local(behind, /datum/sound_effect/stone_drop, 20 + 5 * echoes, TRUE)
	if(echoes == 3)
		apply_unease()

/datum/status_effect/statue_haunting/proc/delayed_scare()
	var/turf/standing = get_turf(owner)
	if(!standing)
		return
	if(!last_was_flicker && !owner.is_blind() && standing.get_lumcount() >= 0.1)
		last_was_flicker = TRUE
		var/atom/movable/screen/fullscreen/shadow = owner.overlay_fullscreen(id, /atom/movable/screen/fullscreen/flash/black)
		shadow.alpha = 0
		animate(shadow, alpha = 155, time = 2)
		animate(alpha = 25, time = 2)
		animate(alpha = 195, time = 3)
		animate(alpha = 0, time = 5)
		addtimer(CALLBACK(owner, TYPE_PROC_REF(/mob, clear_fullscreen), id, FALSE), 1.3 SECONDS)
		if(prolonged_exposure)
			to_chat(owner, span_warning("For a moment, you catch a flash of pale marble at the edge of your vision."))
	else
		last_was_flicker = FALSE
		var/turf/source = get_ranged_target_turf(owner, turn(owner.dir, pick(135, 180, 225)), rand(1, 3))
		if(source)
			owner.playsound_local(source, pick('sound/effects/stonedoor_openclose.ogg', /datum/sound_effect/stone_drop), rand(20, 35), TRUE)
		if(prolonged_exposure)
			to_chat(owner, span_notice((issilicon(owner) || (owner.mob_biotypes & MOB_ROBOTIC)) ? "Rear proximity sensor triggered. No object found." : "The skin between your shoulder blades prickles."))
	apply_unease()

/datum/status_effect/statue_haunting/proc/apply_unease()
	if(issilicon(owner) || (owner.mob_biotypes & MOB_ROBOTIC))
		return
	var/event = prolonged_exposure ? /datum/mood_event/statue_haunting/prolonged : /datum/mood_event/statue_haunting
	SEND_SIGNAL(owner, COMSIG_ADD_MOOD_EVENT, "statue_haunting", event)

/datum/status_effect/statue_haunting/on_remove()
	owner.clear_fullscreen(id, FALSE)
	return ..()

/datum/mood_event/statue_haunting
	description = span_warning("I keep catching myself checking over my shoulder.")
	mood_change = -2
	timeout = 30 SECONDS

/datum/mood_event/statue_haunting/prolonged
	description = span_warning("I can still hear stone dragging across the floor. It's getting closer.")
	mood_change = -4
	timeout = 45 SECONDS

/mob/living/simple_animal/hostile/netherworld/statue/sentience_act()
	faction -= "neutral"
