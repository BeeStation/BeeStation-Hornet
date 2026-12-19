/**
 * Containing the gas of an unwrenched device: the tiles around it must hold air, by a wall, an airtight object or an atmos holofan.
 */

/// Returns TRUE if gas cannot pass into the tile: a closed turf, an atmos holofan or an object that blocks air (a shut door, a window).
/proc/ai_api_tile_holds_gas(turf/tile)
	if(isclosedturf(tile))
		return TRUE
	for(var/atom/thing as anything in tile.contents)
		if(istype(thing, /obj/structure/holosign/barrier/atmos))
			return TRUE
		if(thing.can_atmos_pass == ATMOS_PASS_NO)
			return TRUE
		if(istype(thing, /obj/machinery/door) && thing.density)
			return TRUE
	return FALSE

/// Returns the tiles next to the center that gas could spread into: every side that is not a wall, an airtight object or an atmos holofan.
/proc/ai_api_pipe_device_uncovered_tiles(turf/center)
	var/list/uncovered = list()
	for(var/direction in GLOB.cardinals)
		var/turf/neighbour = get_step(center, direction)
		if(neighbour && !ai_api_tile_holds_gas(neighbour))
			uncovered += neighbour
	return uncovered

/// Returns the tiles as text, "(x,y), (x,y)", capped.
/proc/ai_api_describe_tiles(list/turf/tiles)
	var/list/names = list()
	for(var/turf/tile as anything in tiles)
		if(length(names) >= AI_API_PIPE_DEVICE_MAX_UNCOVERED_LISTED)
			break
		names += "([tile.x],[tile.y])"
	var/more = length(tiles) - length(names)
	return "[names.Join(", ")][more > 0 ? " and [more] more" : ""]"

/// Returns the atmos holofan projector the cyborg carries, or null.
/proc/ai_api_cyborg_find_holofan(mob/living/silicon/robot/borg)
	if(!borg.model)
		return null
	return locate(/obj/item/holosign_creator/atmos) in borg.model.modules

/// Returns why contain cannot be used on the tile, or null when the gas is held. Says which tiles need holofans, and how to get a projector.
/proc/ai_api_pipe_device_containment_problem(mob/living/silicon/robot/borg, turf/center)
	var/list/uncovered = ai_api_pipe_device_uncovered_tiles(center)
	if(!length(uncovered))
		return null
	var/text = "Gas could spread to [ai_api_describe_tiles(uncovered)], which are open. Place an ATMOS holofan on each of them first (cyborg_select_tool the holofan projector, then cyborg_use_tool_on each tile), then call again with contain true."
	if(!ai_api_cyborg_find_holofan(borg))
		text += " You carry no ATMOS holofan projector: Engineering cyborgs carry one, or one can be picked up from Atmospherics. Ask your AI or an engineering cyborg to place the holofans."
	return text
