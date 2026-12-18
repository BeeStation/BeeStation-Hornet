/**
 * Transit tubes. The AI satellite and other places not joined by a walkable way are reached by tube. A route that
 * cannot be walked is tried through the tube stations the cyborg can walk to: the pod of a station is followed
 * along the tube (the way /obj/structure/transit_tube_pod does) to the station it stops at, and the plan walks on from
 * there. Only one ride is planned.
 *
 * The ride is a leg: list(tile before the station, the station, the tile beside the station it ends at, the station it ends at).
 * The walk boards by walking into the station from that tile, as a player does; a station that is shut is opened first.
 */

/// Returns the tube stations on the level.
/proc/ai_api_cyborg_tube_stations(z_level)
	var/list/stations = list()
	for(var/obj/structure/transit_tube/station/station in world)
		if(station.z == z_level)
			stations += station
	return stations

/// Returns the tile from which a cyborg walks into the station to board, and onto which it steps when it gets out.
/proc/ai_api_cyborg_tube_approach(obj/structure/transit_tube/station/station)
	return get_step(station, REVERSE_DIR(station.boarding_dir))

/// Returns the direction a pod leaves the station in, or null if none can: a dispenser makes its own pod, any other station needs one waiting.
/proc/ai_api_cyborg_tube_launch_dir(obj/structure/transit_tube/station/station)
	if(istype(station, /obj/structure/transit_tube/station/dispenser))
		return turn(station.dir, -90)
	var/obj/structure/transit_tube_pod/pod = locate() in station.loc
	if(pod && (pod.dir in station.tube_dirs))
		return pod.dir
	return null

/// Returns the station a pod leaving this station stops at, or null if it ends nowhere or comes back to the start.
/proc/ai_api_cyborg_tube_destination(obj/structure/transit_tube/station/origin)
	var/direction = ai_api_cyborg_tube_launch_dir(origin)
	if(!direction || !origin.has_exit(direction))
		return null
	var/obj/structure/transit_tube/current = origin
	for(var/trace in 1 to AI_API_BORG_TUBE_TRACE_LIMIT)
		var/next_direction = current.get_exit(direction)
		if(!next_direction)
			return null
		var/obj/structure/transit_tube/next
		for(var/obj/structure/transit_tube/tube in get_step(current, next_direction))
			if(tube.has_entrance(next_direction))
				next = tube
				break
		if(!next)
			return null
		current = next
		direction = next_direction
		if(current.should_stop_pod(null, direction))
			return current == origin ? null : current
	return null

/// Returns the tube a ride from the station would use as list(station, approach tile, end station, end tile), or null if it cannot be ridden or ends somewhere a cyborg cannot step out.
/proc/ai_api_cyborg_tube_ride(obj/structure/transit_tube/station/station)
	var/obj/structure/transit_tube/station/end = ai_api_cyborg_tube_destination(station)
	if(!istype(end))
		return null
	var/turf/approach = ai_api_cyborg_tube_approach(station)
	var/turf/exit = ai_api_cyborg_tube_approach(end)
	if(!approach || !exit || exit.density || approach.density)
		return null
	return list(station, approach, end, exit)

/// Tries to finish a plan that cannot reach its goal on foot with one tube ride: walk to a station, ride, walk on. Returns TRUE if that gets closer to the goal than walking alone, and the plan is then filled in.
/proc/ai_api_cyborg_plan_via_tube(mob/living/silicon/robot/borg, datum/ai_api_cyborg_route/plan, datum/ai_api_cyborg_search/search, turf/goal, list/access, flags)
	var/turf/start = plan.start
	var/best_distance = ai_api_cyborg_squared_distance(ai_api_cyborg_closest_reached(search, start, goal), goal)
	var/best_cost = INFINITY
	var/list/best_ride
	var/datum/ai_api_cyborg_search/best_search
	var/turf/best_end
	for(var/obj/structure/transit_tube/station/station as anything in ai_api_cyborg_tube_stations(start.z))
		var/list/ride = ai_api_cyborg_tube_ride(station)
		if(!ride || isnull(search.cost[ride[2]]))
			continue
		var/turf/exit = ride[4]
		var/datum/ai_api_cyborg_search/onward = ai_api_cyborg_run_search(borg, exit, goal, access, flags)
		var/turf/end = onward.reached_goal ? goal : ai_api_cyborg_closest_reached(onward, exit, goal)
		var/distance = ai_api_cyborg_squared_distance(end, goal)
		var/total = search.cost[ride[2]] + AI_API_BORG_TUBE_STEP_COST + (onward.cost[end] || 0)
		if(distance > best_distance || (distance == best_distance && total >= best_cost))
			continue
		best_distance = distance
		best_cost = total
		best_ride = ride
		best_search = onward
		best_end = end
	if(!best_ride)
		return FALSE
	var/turf/approach = best_ride[2]
	var/turf/exit = best_ride[4]
	var/list/before = ai_api_cyborg_search_path(search, start, approach)
	var/list/after = ai_api_cyborg_search_path(best_search, exit, best_end)
	plan.path = before + exit + after
	plan.legs = ai_api_cyborg_door_legs(start, before) + list(list(approach, best_ride[1], exit, best_ride[3])) + ai_api_cyborg_door_legs(exit, after)
	var/list/counted = ai_api_cyborg_count_space(plan.path)
	plan.space_steps = counted[1]
	plan.bare_space_steps = counted[2]
	plan.tube_from = best_ride[1]
	plan.tube_to = best_ride[3]
	if(best_end != goal)
		plan.partial_to = best_end
		plan.short_by = get_dist(best_end, goal)
		plan.blocker = ai_api_cyborg_describe_blocker(borg, best_search, exit, goal, access, best_end)
	return TRUE

/// Walks the cyborg into the station to board its pod. A shut station is opened first, and this is called again.
/proc/ai_api_cyborg_board_tube(mob/living/silicon/robot/borg, obj/structure/transit_tube/station/station)
	if(QDELETED(borg) || QDELETED(station))
		return
	if(!istype(station, /obj/structure/transit_tube/station/dispenser))
		if(!(locate(/obj/structure/transit_tube_pod) in station.loc))
			return // Wait for a pod.
		if(station.open_status == STATION_TUBE_CLOSED)
			station.attack_hand(borg, list())
			return
		if(station.open_status != STATION_TUBE_OPEN)
			return
	step(borg, station.boarding_dir)

/// Lets the cyborg out of a pod that has stopped at an open station. A dispensed pod falls apart at its stop and needs no help.
/proc/ai_api_cyborg_leave_pod(mob/living/silicon/robot/borg)
	var/obj/structure/transit_tube_pod/pod = borg.loc
	if(!istype(pod) || pod.moving)
		return
	for(var/obj/structure/transit_tube/station/station in pod.loc)
		if(!station.pod_moving && station.open_status == STATION_TUBE_OPEN)
			borg.forceMove(pod.loc)
			pod.update_appearance(UPDATE_ICON_STATE)
		return

/// What is told when a plan rides a tube.
/datum/ai_api_cyborg_route/proc/describe_tube()
	if(!tube_from)
		return ""
	return "No walkable route; riding the transit tube at [ai_api_cyborg_coordinate_text(tube_from)] to [ai_api_cyborg_coordinate_text(tube_to)], then re-planning. "

/// Returns the leg's text for the walk: where the ride starts and ends.
/proc/ai_api_cyborg_tube_label(obj/structure/transit_tube/station/station)
	return "tube station at [ai_api_cyborg_coordinate_text(station)] in [strip_html_simple(get_area_name(station, TRUE), AI_API_BORG_MAX_QUERY_LENGTH)]"

/// Returns TRUE if the cyborg is sitting in a tube pod.
/datum/ai_controller/ai_api_cyborg/proc/is_riding_tube()
	var/mob/living/silicon/robot/borg = get_borg()
	return borg && istype(borg.loc, /obj/structure/transit_tube_pod)

/// Returns the tile to walk to for a tube leg: to the tile before the station, then into it; null with route_failure set if it cannot be boarded.
/datum/ai_controller/ai_api_cyborg/proc/get_tube_hop(list/leg)
	var/mob/living/silicon/robot/borg = get_borg()
	var/obj/structure/transit_tube/station/station = leg[2]
	var/turf/approach = leg[1]
	var/turf/exit = leg[3]
	var/obj/structure/transit_tube/station/end = leg[4]
	var/turf/here = get_turf(borg)
	if(!QDELETED(end) && here == end.loc)
		return exit // Off the pod: step out beside the station.
	if(QDELETED(station))
		route_failure = "The transit tube station you were going to use is gone. Plan again with cyborg_route or ask your AI on binary."
		return null
	if(here != approach)
		return get_leg_waypoint(borg, approach)
	if(++door_attempts > AI_API_BORG_MAX_BOARD_ATTEMPTS)
		route_failure = "Stopped at the [ai_api_cyborg_tube_label(station)]: could not board a pod after [door_attempts - 1] tries (no pod, or it will not open). Ask your AI on binary or try another way."
		return null
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_cyborg_board_tube), borg, station)
	return approach

/// Waits inside a tube pod until it stops, letting the cyborg out when it does. Not a step of the move: it never ends the task.
/datum/ai_behavior/ai_api_borg_task/ride
	behavior_flags = AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION

/datum/ai_behavior/ai_api_borg_task/ride/setup(datum/ai_controller/controller, target_key)
	return TRUE

/datum/ai_behavior/ai_api_borg_task/ride/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/datum/ai_controller/ai_api_cyborg/borg_controller = controller
	if(!borg_controller.is_riding_tube())
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	ai_api_cyborg_leave_pod(borg_controller.get_borg())
	return AI_BEHAVIOR_DELAY

/datum/ai_behavior/ai_api_borg_task/ride/finish_action(datum/ai_controller/controller, succeeded, target_key)
	return // The ride is one leg of the move, whose end is the move's own business.

/// Lists the tube stations of the level: where they are, whether the cyborg can walk to them, and where a ride from each ends.
/datum/ai_api_tool/borg_action/list_transit
	name = "cyborg_list_transit"
	description = "List transit tube stations on your level: where, whether you can walk to each, and where a ride ends. The AI satellite is usually reached this way."

/datum/ai_api_tool/borg_action/list_transit/build_input_schema()
	return make_schema(list())

/datum/ai_api_tool/borg_action/list_transit/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_charged_borg(brain)
	if(!istype(borg))
		return borg
	var/turf/start = get_turf(borg)
	var/datum/ai_api_cyborg_search/search = ai_api_cyborg_run_search(borg, start, null, ai_api_cyborg_access(borg), AI_API_BORG_ROUTE_ASSISTED_DOORS | ai_api_cyborg_space_flags(borg))
	var/list/lines = list()
	for(var/obj/structure/transit_tube/station/station as anything in ai_api_cyborg_tube_stations(start.z))
		var/list/ride = ai_api_cyborg_tube_ride(station)
		var/turf/approach = ai_api_cyborg_tube_approach(station)
		var/reachable = approach && !isnull(search.cost[approach])
		var/leads = ride ? "a ride ends at the [ai_api_cyborg_tube_label(ride[3])]" : "no ride from it now (no pod waiting, or the tube does not end at a station)"
		lines += "[ai_api_cyborg_tube_label(station)], board from [ai_api_cyborg_coordinate_text(approach)], [reachable ? "you can walk there" : "you cannot walk there"]: [leads]."
		if(length(lines) >= AI_API_BORG_ROUTE_MAX_AREAS * 2)
			break
	if(!length(lines))
		return success("There are no transit tube stations on your level.")
	return success("Transit tube stations (cyborg_move_to a station's board-from tile, then cyborg_move_to the far side; a route rides one automatically when you cannot walk):\n[lines.Join("\n")]")
