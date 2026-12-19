/**
 * Moves further than one path allows are walked in hops: open tiles along the straight line to the destination,
 * each pathed on its own, so no single pathfinding call is longer than AI_API_BORG_PATH_LENGTH.
 *
 * The final target stays in BB_API_BORG_MOVE_TARGET. The current hop is in BB_API_BORG_MOVE_HOP and is dropped when
 * reached or when it fails, and the next planning pass picks another.
 */
/datum/ai_controller/ai_api_cyborg
	/// Hop tiles that could not be reached during the running move, so they are not picked again.
	var/list/rejected_hops
	/// Hops that failed in a row during the running move.
	var/hop_failures = 0

/// Returns the deciseconds a step takes for the cyborg.
/proc/ai_api_cyborg_step_delay(mob/living/silicon/robot/borg)
	return max(borg.cached_multiplicative_slowdown, AI_API_BORG_MIN_MOVE_DELAY)

/// Returns about how many seconds the cyborg needs to walk this many steps.
/proc/ai_api_cyborg_travel_seconds(mob/living/silicon/robot/borg, steps)
	return CEILING(steps * ai_api_cyborg_step_delay(borg) / (1 SECONDS), 1)

/// Returns how long a move over this many tiles may take before it gives up, scaled with the distance.
/proc/ai_api_cyborg_move_timeout(mob/living/silicon/robot/borg, distance)
	return max(AI_API_BORG_MOVE_TIMEOUT, distance * ai_api_cyborg_step_delay(borg) * AI_API_BORG_MOVE_TIME_SLACK)

/// Returns the tile the given distance along the straight line from the origin to the destination, or the destination if it is nearer.
/proc/ai_api_cyborg_hop_point(turf/origin, turf/destination, distance)
	var/total = get_dist(origin, destination)
	if(total <= distance)
		return destination
	var/fraction = distance / total
	var/hop_x = clamp(origin.x + round((destination.x - origin.x) * fraction), 1, world.maxx)
	var/hop_y = clamp(origin.y + round((destination.y - origin.y) * fraction), 1, world.maxy)
	return locate(hop_x, hop_y, origin.z)

/// Returns the open tile for the next hop toward the destination, or null if there is none. Rejected tiles are skipped.
/// Looks near the point one hop along the line, and tries shorter hops if that area has no open tile.
/proc/ai_api_cyborg_pick_hop(mob/living/silicon/robot/borg, turf/destination, list/rejected)
	var/turf/start = get_turf(borg)
	if(!start || !destination || start.z != destination.z)
		return null
	var/hop_distance = AI_API_BORG_HOP_DISTANCE
	for(var/attempt in 1 to AI_API_BORG_HOP_SHRINK_STEPS)
		var/turf/ideal = ai_api_cyborg_hop_point(start, destination, hop_distance)
		var/turf/best = ai_api_cyborg_best_hop_near(borg, ideal, destination, rejected)
		if(best)
			return best
		hop_distance = max(round(hop_distance / 2), 1)
	return null

/// Returns the open tile within the hop search radius of the point that is nearest to the destination, or null.
/proc/ai_api_cyborg_best_hop_near(mob/living/silicon/robot/borg, turf/ideal, turf/destination, list/rejected)
	var/turf/best
	var/best_distance
	var/borg_distance = get_dist(borg, destination)
	for(var/turf/candidate as anything in RANGE_TURFS(AI_API_BORG_HOP_SEARCH_RADIUS, ideal))
		if(candidate in rejected)
			continue
		var/distance = get_dist(candidate, destination)
		if(distance >= borg_distance || (!isnull(best_distance) && distance >= best_distance))
			continue
		if(!ai_api_cyborg_can_stand_on(borg, candidate))
			continue
		best = candidate
		best_distance = distance
	return best

/// Forgets the hops of the running move.
/datum/ai_controller/ai_api_cyborg/proc/reset_move_state()
	rejected_hops = null
	hop_failures = 0
	route_legs = null
	door_attempts = 0
	route_failure = null
	reset_route_walk()
	clear_blackboard_key(BB_API_BORG_MOVE_HOP)

/// Returns TRUE if the running move is walked in hops: the target is too far for one path, doors have to be opened on the way, or it crosses space.
/datum/ai_controller/ai_api_cyborg/proc/needs_hops(atom/target)
	if(has_route_legs() || route_follows_plan)
		return TRUE
	var/turf/destination = get_turf(target)
	var/turf/start = get_turf(pawn)
	return destination && start && start.z == destination.z && get_dist(start, destination) > AI_API_BORG_HOP_DISTANCE

/// Returns the hop the cyborg is walking to, picking a new one if it has none. Null if there is no open tile toward the target.
/datum/ai_controller/ai_api_cyborg/proc/get_current_hop()
	var/turf/hop = blackboard[BB_API_BORG_MOVE_HOP]
	if(hop)
		return hop
	if(route_job)
		return null // A route is being planned: wait where you stand.
	var/mob/living/silicon/robot/borg = get_borg()
	var/atom/target = blackboard[BB_API_BORG_MOVE_TARGET]
	if(!borg || QDELETED(target))
		return null
	if(has_route_legs())
		hop = get_leg_hop()
		if(route_failure)
			return null
	if(!hop && route_follows_plan)
		hop = get_path_hop(null)
		if(route_failure)
			return null
	if(route_job)
		return null
	if(!hop)
		hop = ai_api_cyborg_pick_hop(borg, get_turf(target), rejected_hops)
	if(hop)
		set_blackboard_key(BB_API_BORG_MOVE_HOP, hop)
	return hop

/// Called when a hop ended. A reached hop just lets the next one be picked; a failed one is remembered, and too many end the move.
/datum/ai_controller/ai_api_cyborg/proc/hop_finished(succeeded)
	if(task_kind != AI_API_BORG_TASK_MOVE)
		return
	var/turf/hop = blackboard[BB_API_BORG_MOVE_HOP]
	clear_blackboard_key(BB_API_BORG_MOVE_HOP)
	if(succeeded)
		hop_failures = 0
		return
	if(!has_route_legs() && !needs_hops(blackboard[BB_API_BORG_MOVE_TARGET]))
		return // Cancelled because the target is now near enough to walk to directly.
	LAZYADD(rejected_hops, hop)
	route_replan_needed = route_follows_plan // A hop of a route walked along its own tiles failed: plan again from where the cyborg is.
	hop_failures++
	if(hop_failures >= AI_API_BORG_MAX_HOP_FAILURES)
		fail_hop()

/// Ends the move because no hop could be found: with the reason the route gave, or after a search for what blocks the way.
/datum/ai_controller/ai_api_cyborg/proc/fail_hop()
	if(route_failure)
		fail_task(route_failure)
		return
	fail_after_blockage_search(CALLBACK(src, PROC_REF(get_hop_failure_text)))

/// Returns why a staged move could not go on, and what to do about it. blockage is what the search found to block the way, or empty.
/datum/ai_controller/ai_api_cyborg/proc/get_hop_failure_text(blockage = "")
	var/mob/living/silicon/robot/borg = get_borg()
	var/atom/target = blackboard[BB_API_BORG_MOVE_TARGET]
	if(!borg || QDELETED(target))
		return "The destination is gone."
	var/area/here = get_area(borg)
	var/here_name = here ? strip_html_simple(here.name, AI_API_BORG_MAX_QUERY_LENGTH) : "an unknown place"
	if(!hop_failures)
		return "Found no open tile toward the destination from [here_name]. [blockage]"
	return "Got stuck in [here_name] after [hop_failures] failed hops. [blockage]"

/// Returns a sentence saying what blocked the plan of the running move when it was made, or an empty text. It cannot search again: this is for failures reported on the spot.
/datum/ai_controller/ai_api_cyborg/proc/get_move_blockage_text()
	return route_blockage_note
