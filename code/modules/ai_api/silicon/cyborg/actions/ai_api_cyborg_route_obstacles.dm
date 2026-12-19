/**
 * Things that are not solid to the pathfinder but stop a robot: plastic flaps and other structures whose own
 * CanPass refuses the cyborg. The route search asks the game's CanPass for the cyborg itself, so it goes around
 * them, and the explanations name them with where they are and what can be done.
 */

/// Returns the non-solid structure or machine on the tile that refuses the cyborg stepping in from the neighbouring tile, or null. Solid things are the search's own business.
/proc/ai_api_cyborg_obstacle_on(mob/living/silicon/robot/borg, turf/tile, turf/from)
	if(!tile || !from)
		return null
	var/entry_direction = get_dir(tile, from)
	for(var/atom/movable/thing in tile)
		if(thing.density || (!isstructure(thing) && !ismachinery(thing)))
			continue
		if(!thing.CanPass(borg, entry_direction))
			return thing
	return null

/// Returns the first thing on the path that stops the cyborg as it is now (a robot-blocking structure, a solid thing, a creature in the way), as text with where it is and what to do, or null if nothing does.
/proc/ai_api_cyborg_describe_path_blocker(mob/living/silicon/robot/borg, list/path)
	var/turf/previous = get_turf(borg)
	for(var/turf/step as anything in path)
		var/atom/obstacle = ai_api_cyborg_obstacle_on(borg, step, previous)
		if(obstacle)
			return ai_api_cyborg_describe_obstacle(obstacle)
		for(var/atom/movable/thing in step)
			if(thing != borg && thing.density && !istype(thing, /obj/machinery/door))
				return ai_api_cyborg_describe_in_way(thing)
		previous = step
	return null

/// Returns "plastic flaps at (99,97)" with what to do about a structure a robot cannot pass.
/proc/ai_api_cyborg_describe_obstacle(atom/obstacle)
	return "[strip_html_simple(obstacle.name, AI_API_BORG_MAX_QUERY_LENGTH)] at [ai_api_cyborg_coordinate_text(obstacle)] stops robots. To get past: go another way (pick a different destination), ask your AI on binary or an engineer to remove it, or take it apart yourself if you carry the tools (a screwdriver unanchors plastic flaps, then wirecutters cut them)."

/// Returns what stands in the way, with where, and what to do. A creature is told apart from an object.
/proc/ai_api_cyborg_describe_in_way(atom/movable/thing)
	var/place = ai_api_cyborg_coordinate_text(thing)
	var/name = strip_html_simple(thing.name, AI_API_BORG_MAX_QUERY_LENGTH)
	if(ismob(thing))
		return "[name] is standing at [place]. Wait for them to move, ask them to step aside, or go another way."
	return "[name] at [place] is in the way. Go another way, or ask your AI on binary to have it moved."
