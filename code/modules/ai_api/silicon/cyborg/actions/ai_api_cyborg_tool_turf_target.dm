/// Direction words that name a tile next to the cyborg, for floors, walls and cables, which have no name to look up.
#define AI_API_TURF_TARGET_DIRECTIONS list("north" = NORTH, "south" = SOUTH, "east" = EAST, "west" = WEST, "northeast" = NORTHEAST, "northwest" = NORTHWEST, "southeast" = SOUTHEAST, "southwest" = SOUTHWEST)
/// The word that names the tile the cyborg stands on.
#define AI_API_TURF_TARGET_HERE "here"

/**
 * Returns list(turf, label) if the "target" argument names a tile (a direction, or "here"), otherwise null.
 *
 * Floors and walls are not things cyborg_look lists, so tools that click them (welder on a wall, tiles on plating,
 * cable on a floor) name the tile by direction instead, as cyborg_deconstruct does.
 */
/datum/ai_api_tool/borg_action/proc/resolve_turf_target(mob/living/silicon/robot/borg, list/input)
	var/query = get_text_arg(input, "target", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return null
	query = lowertext(trim(query))
	if(query == AI_API_TURF_TARGET_HERE)
		var/turf/here = get_turf(borg)
		return here ? list(here, "the [here.name] you stand on") : null
	var/list/parsed = ai_api_cyborg_parse_coordinates(query)
	if(parsed)
		var/turf/tile = locate(clamp(parsed[1], 1, world.maxx), clamp(parsed[2], 1, world.maxy), borg.z)
		return (tile && get_dist(borg, tile) <= 1) ? list(tile, "the [tile.name] at [ai_api_cyborg_coordinate_text(tile)]") : null // Only the tiles next to the cyborg can be clicked.
	var/list/directions = AI_API_TURF_TARGET_DIRECTIONS
	var/direction = directions[query]
	if(!direction)
		return null
	var/turf/beside = get_step(borg, direction)
	return beside ? list(beside, "the [beside.name] to the [query]") : null

#undef AI_API_TURF_TARGET_DIRECTIONS
#undef AI_API_TURF_TARGET_HERE
