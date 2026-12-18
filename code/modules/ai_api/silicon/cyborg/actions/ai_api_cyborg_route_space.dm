/**
 * Moving in space. A cyborg can enter a space tile in two ways, and a route may use only those:
 * - Ion thrusters (the upgrade, `ionpulse`) or a spacewalk ability: any space tile.
 * - Pushing off something. /mob/Process_Spacemove asks for a backup within one tile: a dense turf, a lattice or
 *   catwalk, or a fixed dense object. With one there is no drift; without one, the first step drifts on.
 */

/// Returns the route flags for the space the cyborg can enter: any tile with thrusters or a spacewalk, else those it can push off from.
/proc/ai_api_cyborg_space_flags(mob/living/silicon/robot/borg)
	if(borg.ionpulse || HAS_TRAIT(borg, TRAIT_SPACEWALK))
		return AI_API_BORG_ROUTE_SPACE_ANY
	return AI_API_BORG_ROUTE_SPACE_PUSHOFF

/// Returns TRUE if there is something beside the space tile (or on it) to push off from, as /mob/get_spacemove_backup counts it.
/proc/ai_api_cyborg_space_support(turf/candidate)
	for(var/turf/around as anything in RANGE_TURFS(1, candidate))
		if(around.density)
			return TRUE
		for(var/atom/movable/thing as anything in around)
			if(ismob(thing))
				continue
			if(istype(thing, /obj/structure/lattice) || (thing.density && thing.anchored))
				return TRUE
	return FALSE

/// Returns TRUE if the route flags let the walk enter the space tile.
/proc/ai_api_cyborg_space_allowed(turf/candidate, flags)
	if(flags & AI_API_BORG_ROUTE_SPACE_ANY)
		return TRUE
	return (flags & AI_API_BORG_ROUTE_SPACE_PUSHOFF) && ai_api_cyborg_space_support(candidate)

/// Returns how many of the tiles are space, and how many of those have nothing to push off from (so only thrusters get over them), as list(space, bare).
/proc/ai_api_cyborg_count_space(list/path)
	var/space = 0
	var/bare = 0
	for(var/turf/step as anything in path)
		if(!isspaceturf(step))
			continue
		space++
		if(!ai_api_cyborg_space_support(step))
			bare++
	return list(space, bare)

/// Switches the ion thrusters on if the cyborg has them off. Returns TRUE if it did. Needs no client.
/proc/ai_api_cyborg_prepare_thrusters(mob/living/silicon/robot/borg)
	if(!borg.ionpulse || borg.ionpulse_on || HAS_TRAIT(borg, TRAIT_SPACEWALK))
		return FALSE
	borg.toggle_ionpulse()
	return borg.ionpulse_on

/// Returns the hint for getting over space the cyborg cannot enter.
/proc/ai_api_cyborg_space_advice()
	return "Get ion thrusters (a cyborg upgrade from robotics), have your AI or an engineer build a lattice or catwalk along the way, or use a transit tube if one runs there."
