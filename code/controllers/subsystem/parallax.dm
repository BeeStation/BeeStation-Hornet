/// Define for the pickweight value where you get no parallax
#define PARALLAX_NONE "parallax_none"

SUBSYSTEM_DEF(parallax)
	name = "Parallax"
	ss_flags = SS_NO_FIRE
	var/planet_x_offset = 128
	var/planet_y_offset = 128
	/// A random parallax layer that we sent to every player
	var/atom/movable/screen/parallax_layer/random/random_layer
	/// Weighted list with the parallax layers we could spawn
	var/random_parallax_weights = list(
		/atom/movable/screen/parallax_layer/random/space_gas = 35,
		/atom/movable/screen/parallax_layer/random/asteroids = 35,
		PARALLAX_NONE = 30,
	)
	/// Once this many clients are connected, ghosts stop seeing parallax follow their movement. 0 to disable
	var/throttle_ghost_pop = 0
	/// Once this many clients are connected, nobody sees parallax follow their movement. 0 to disable
	var/throttle_all_pop = 0

//These are cached per client so needs to be done asap so people joining at roundstart do not miss these.
/datum/controller/subsystem/parallax/PreInit()
	set_random_parallax_layer(pick_weight(random_parallax_weights))
	planet_y_offset = rand(100, 160)
	planet_x_offset = rand(100, 160)

/datum/controller/subsystem/parallax/Initialize()
	throttle_ghost_pop = CONFIG_GET(number/parallax_ghost_disable_pop)
	throttle_all_pop = CONFIG_GET(number/parallax_disable_pop)
	return SS_INIT_SUCCESS

/// Returns TRUE if the passed client's parallax should stay still rather than follow its perspective, see config/performance.txt
/datum/controller/subsystem/parallax/proc/is_parallax_frozen(client/viewer)
	var/client_count = length(GLOB.clients_unsafe)
	if(throttle_all_pop && client_count >= throttle_all_pop)
		return TRUE
	if(throttle_ghost_pop && client_count >= throttle_ghost_pop && isobserver(viewer?.mob))
		return TRUE
	return FALSE

/// Generate a random layer for parallax
/datum/controller/subsystem/parallax/proc/set_random_parallax_layer(picked_parallax)
	if(picked_parallax == PARALLAX_NONE)
		return

	random_layer = new picked_parallax(null,  /* hud_owner = */ null, /* owner = */ null, /* template = */ TRUE)
	RegisterSignal(random_layer, COMSIG_QDELETING, PROC_REF(clear_references))
	random_layer.get_random_look()

/**
 * Change the random parallax layer after it's already been set.
 * Setting [update_player_huds] to TRUE will also replace them in the players client images, if it was set
 */
/datum/controller/subsystem/parallax/proc/swap_out_random_parallax_layer(atom/movable/screen/parallax_layer/new_type, update_player_huds = TRUE)
	set_random_parallax_layer(new_type)

	if(!update_player_huds)
		return

	// Parallax is one of the first things to be set (during client join), so rarely is anything fast enough to swap it out
	// That's why we need to swap the layers out for fast joining clients :/
	for(var/client/client as anything in GLOB.clients)
		// gotta clear things out
		var/atom/movable/screen/parallax_home/instance = client?.eye_parallax
		if(isnull(instance))
			continue
		instance.regenerate_layers()
		instance.update_parallax()

/datum/controller/subsystem/parallax/proc/clear_references()
	SIGNAL_HANDLER
	random_layer = null

/// Called at the end of SSstation setup, in-case we want to run some code that would otherwise be too early to run (like GLOB. stuff)
/datum/controller/subsystem/parallax/proc/post_station_setup()
	random_layer?.apply_global_effects()

/// Return the most dominant color, if we have a colored background (mostly nebula gas)
/datum/controller/subsystem/parallax/proc/get_parallax_color()
	return astype(random_layer, /atom/movable/screen/parallax_layer/random/space_gas)?.parallax_color

#undef PARALLAX_NONE
