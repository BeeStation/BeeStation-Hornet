/**
 * The doors of a planned walk. A move walks up to each closed door that does not open when walked into (a firelock,
 * a bolted airlock), opens it the way a player cyborg does, walks onto its tile and goes on.
 *
 * The legs are driven through the hop of the staged move (see get_current_hop): a leg's hop is the tile before the
 * door, then the tile of the door once it is open.
 */
/datum/ai_controller/ai_api_cyborg
	/// The doors the running move still has to open, in order: list(tile before it, the door, the tile of the door).
	var/list/route_legs
	/// Times the door of the current leg was clicked.
	var/door_attempts = 0
	/// Why the running move had to stop at a door, or null.
	var/route_failure

/// The pathfinder reads the access of the cyborg's hands. The access of a cyborg is on its internal card.
/datum/ai_controller/ai_api_cyborg/get_access()
	var/mob/living/silicon/robot/borg = get_borg()
	return borg ? ai_api_cyborg_access(borg) : list()

/// Returns TRUE if the running move has doors left to open.
/datum/ai_controller/ai_api_cyborg/proc/has_route_legs()
	return length(route_legs) > 0

/// Sets the doors the running move has to open.
/datum/ai_controller/ai_api_cyborg/proc/set_route_legs(list/legs)
	route_legs = legs?.Copy()
	door_attempts = 0
	route_failure = null

/// Starts planning the doors and the route of the running move from where the cyborg stands, as a job of the work subsystem. The move waits for it, and ends with the reason if there is no full route.
/datum/ai_controller/ai_api_cyborg/proc/plan_move_legs()
	var/mob/living/silicon/robot/borg = get_borg()
	var/atom/target = blackboard[BB_API_BORG_MOVE_TARGET]
	if(!borg || QDELETED(target))
		return FALSE
	cancel_route_job()
	var/job = ai_api_cyborg_queue_plan(borg, get_turf(target), CALLBACK(src, PROC_REF(on_move_planned)))
	if(istext(job))
		fail_task(job)
		return FALSE
	route_job = job
	return TRUE

/// Takes the plan of plan_move_legs, or ends the move if there is no full route.
/datum/ai_controller/ai_api_cyborg/proc/on_move_planned(datum/ai_api_work/cyborg_route/job)
	if(route_job != job)
		return
	route_job = null
	var/datum/ai_api_cyborg_route/plan = job.result
	if(job.error_text || !plan)
		fail_task(job.error_text || "The route could not be planned.")
		return
	if(plan.refusal)
		fail_task(plan.refusal)
		return
	if(plan.partial_to)
		fail_task(plan.describe_partial())
		return
	set_route_plan(plan)

/// Returns the tile to walk to for the next door leg, or null if the legs are done (or route_failure says why the move cannot go on).
/// Opens the door of the leg when the cyborg stands before it.
/datum/ai_controller/ai_api_cyborg/proc/get_leg_hop()
	var/mob/living/silicon/robot/borg = get_borg()
	var/turf/here = get_turf(borg)
	while(has_route_legs())
		var/list/leg = route_legs[1]
		var/turf/approach = leg[1]
		var/obj/machinery/door/door = leg[2]
		var/turf/door_turf = leg[3]
		if(here == door_turf)
			route_legs.Cut(1, 2)
			door_attempts = 0
			continue
		if(istype(leg[2], /obj/structure/transit_tube/station))
			var/tube_hop = get_tube_hop(leg)
			if(route_failure)
				return null
			return tube_hop
		if(QDELETED(door) || !door.density)
			return get_leg_waypoint(borg, door_turf)
		if(door.operating || here != approach)
			return get_leg_waypoint(borg, approach)
		route_failure = get_door_failure(door)
		if(route_failure)
			return null
		door_attempts++
		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_cyborg_help_door), borg, door)
		return approach
	return null

/// Returns why the cyborg cannot get the door open, or null if it should try again.
/datum/ai_controller/ai_api_cyborg/proc/get_door_failure(obj/machinery/door/door)
	var/problem = ai_api_cyborg_door_problem(door, ai_api_cyborg_access(get_borg()))
	if(problem)
		return "Stopped at [ai_api_cyborg_door_label(door)]: it is [problem]. To get past: ask your AI on binary to open it, or go another way (cyborg_route shows the doors on a route)."
	if(door_attempts >= AI_API_BORG_MAX_DOOR_ATTEMPTS)
		return "Stopped at [ai_api_cyborg_door_label(door)]: it would not open after [door_attempts] tries. Ask your AI on binary to open it, try cyborg_door_control or cyborg_click on it, or go another way."
	return null

/// Returns the tile to walk to for reaching the point: the point itself, or a hop toward it if it is far.
/datum/ai_controller/ai_api_cyborg/proc/get_leg_waypoint(mob/living/silicon/robot/borg, turf/point)
	if(route_follows_plan)
		return get_path_hop(point) || point
	if(get_dist(borg, point) <= AI_API_BORG_HOP_DISTANCE)
		return point
	return ai_api_cyborg_pick_hop(borg, point, rejected_hops) || point

/// Clicks the closed door the way a player cyborg does: a firelock with an empty hand, a bolted airlock with its bolt click, any other airlock with its open click.
/proc/ai_api_cyborg_help_door(mob/living/silicon/robot/borg, obj/machinery/door/door)
	if(QDELETED(borg) || QDELETED(door) || !door.density)
		return
	if(istype(door, /obj/machinery/door/firedoor))
		door.attack_robot(borg, list())
		return
	if(door.locked)
		door.BorgCtrlClick(borg)
		return
	door.BorgShiftClick(borg)
