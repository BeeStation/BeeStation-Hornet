/**
 * Checks that decide whether a cyborg may build on a tile. A structure never goes on a creature, never seals a
 * creature into a one-tile space and never walls the builder in.
 */

/// Returns why the cyborg may not build this kind of thing on the tile, as text, or null if it may.
/proc/ai_api_cyborg_build_tile_problem(mob/living/silicon/robot/borg, turf/tile, datum/ai_api_cyborg_build_kind/kind)
	if(!tile || tile.z != borg.z)
		return "the tile is not on your level."
	if(get_dist(borg, tile) > AI_API_BORG_BUILD_MAX_DISTANCE)
		return "the tile is more than [AI_API_BORG_BUILD_MAX_DISTANCE] tiles from you. Walk closer first."
	if(kind.over_space)
		if(!isspaceturf(tile))
			return "the tile is not open space."
		return null
	if(!isfloorturf(tile))
		return "the tile is not a floor you can build on."
	if(locate(/obj/machinery/door) in tile)
		return "there is a door on the tile."
	for(var/mob/living/occupant in tile)
		if(occupant != borg)
			return "[strip_html_simple(occupant.name, AI_API_BORG_MAX_QUERY_LENGTH)] is on the tile."
	if(!(locate(kind.result_type) in tile) && tile.is_blocked_turf(TRUE))
		return "something solid is already on the tile."
	return ai_api_cyborg_build_seal_problem(tile)

/// Returns text if a structure on the tile would leave a creature next to it with no way out, or null.
/proc/ai_api_cyborg_build_seal_problem(turf/tile)
	for(var/direction in GLOB.cardinals)
		var/turf/side = get_step(tile, direction)
		if(!side || !(locate(/mob/living) in side))
			continue
		if(!length(ai_api_cyborg_combat_open_neighbours(side, tile)))
			return "it would seal in someone on the next tile, who has no other way out."
	return null
