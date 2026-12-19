/**
 * What counts as a hull breach.
 *
 * A breach is a hole that leaks air: a space turf with an open, non-space floor tile on one of its four sides, nothing
 * (wall, window, door) stopping air between them, where that floor is below the safe pressure or still venting.
 * Space that is only part of the map, such as the edge of an area or space behind a wall, is not a breach.
 *
 * No roundstart baseline of space turfs is kept. It would cost a sweep of every station turf and a registry that goes
 * stale; the air adjacency the game itself uses says the same thing without it, and a roundstart hole that leaks air
 * is a hole a cyborg should patch anyway.
 */

/// Returns the floor tile that the space turf leaks air from, or null if the turf is not a breach.
/proc/ai_api_find_breach_floor(turf/hole)
	if(!isspaceturf(hole) || istransitturf(hole))
		return null
	for(var/direction in GLOB.cardinals)
		var/turf/open/floor = get_step(hole, direction)
		if(ai_api_floor_leaks_into(floor, hole))
			return floor
	return null

/// Returns TRUE if the floor is an open station floor that shares air with the space turf and is low on air or still venting.
/proc/ai_api_floor_leaks_into(turf/open/floor, turf/hole)
	if(!istype(floor) || isspaceturf(floor) || floor.blocks_air || floor.planetary_atmos)
		return FALSE
	if(!floor.atmos_adjacent_turfs?[hole])
		return FALSE
	var/datum/gas_mixture/air = floor.return_air()
	return floor.excited || !air || air.return_pressure() < AI_API_BREACH_MAX_PRESSURE

/// Returns "x,y" for the turf, the form the cyborg's movement and look tools accept.
/proc/ai_api_turf_coordinates(turf/place)
	return "[place.x],[place.y]"

/// Returns the space turf of the need's breach as it is now, or null if the need is not a breach.
/datum/ai_api_need/proc/get_breach_turf()
	return length(breach_place) ? locate(breach_place[1], breach_place[2], breach_place[3]) : null

/// Returns TRUE if the need is not a breach, or its breach is still a leaking hole.
/datum/ai_api_need/proc/is_breach_still_open()
	if(!breach_place)
		return TRUE
	return !!ai_api_find_breach_floor(get_breach_turf())
