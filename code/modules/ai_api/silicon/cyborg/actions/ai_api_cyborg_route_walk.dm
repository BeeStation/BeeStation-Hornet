/**
 * Walking a planned route through space. Straight-line hops and the pathfinder know nothing about which space tiles
 * a cyborg may enter, so a route that crosses space is walked along its own tiles: each hop is a stretch of the plan,
 * given to the movement loop as its path. If the cyborg ends up off the plan (it drifted, or something moved in the
 * way), the route is planned again from where it is.
 */
/datum/ai_controller/ai_api_cyborg
	/// Tiles of the planned route, from the one after the start to its end.
	var/list/route_path
	/// The tile the planned route starts from.
	var/turf/route_start
	/// TRUE if the planned route crosses space, so it is walked along its own tiles.
	var/route_uses_space = FALSE
	/// TRUE if the route is walked along its own tiles: it crosses space, or it goes around something the pathfinder would walk into.
	var/route_follows_plan = FALSE
	/// The tiles of the stretch walked to the current hop, handed to the movement loop as its path.
	var/list/hop_walk_path
	/// TRUE when the route has to be planned again from where the cyborg is.
	var/route_replan_needed = FALSE
	/// Times the route was planned again during the running move.
	var/route_replans = 0
	/// The job of the work subsystem that is planning the route again or looking for what blocks the move, or null. While it runs the cyborg waits where it stands.
	var/datum/ai_api_work/cyborg_route/route_job
	/// What blocked the plan of the running move, as the plan said it, for failures that cannot wait for a new search. Empty if nothing did.
	var/route_blockage_note = ""

/// Takes the plan for the running move: its doors, and its tiles if it crosses space.
/datum/ai_controller/ai_api_cyborg/proc/set_route_plan(datum/ai_api_cyborg_route/plan)
	set_route_legs(plan.legs)
	route_path = plan.path.Copy()
	route_start = plan.start
	route_uses_space = plan.space_steps > 0
	route_follows_plan = route_uses_space || plan.avoided_obstacle || length(plan.fire_tiles)
	route_replan_needed = FALSE
	hop_walk_path = null
	route_blockage_note = plan.partial_to ? "[plan.describe_partial(TRUE)] " : ""

/// Forgets the route of the running move.
/datum/ai_controller/ai_api_cyborg/proc/reset_route_walk()
	route_path = null
	route_start = null
	route_uses_space = FALSE
	route_follows_plan = FALSE
	hop_walk_path = null
	route_replan_needed = FALSE
	route_replans = 0
	route_blockage_note = ""
	cancel_route_job()

/datum/ai_controller/ai_api_cyborg/Destroy(force)
	cancel_route_job()
	return ..()

/// Cancels the route job the controller waits for, without telling anyone.
/datum/ai_controller/ai_api_cyborg/proc/cancel_route_job()
	if(route_job)
		SSai_api_work.cancel_work(route_job, TRUE)
		route_job = null

/// Starts planning the running move again from where the cyborg is, as a job of the work subsystem. Returns FALSE and sets route_failure if it cannot go on. Returns TRUE if the job runs.
/datum/ai_controller/ai_api_cyborg/proc/start_replan()
	if(route_job)
		return TRUE
	var/mob/living/silicon/robot/borg = get_borg()
	var/atom/target = blackboard[BB_API_BORG_MOVE_TARGET]
	if(!borg || QDELETED(target))
		return FALSE
	if(++route_replans > AI_API_BORG_MAX_REPLANS)
		route_failure = "Could not keep to the route: you were pushed or drifted off it [route_replans - 1] times. Stop with cyborg_stop, get hold of something fixed, and try cyborg_move_to again."
		return FALSE
	var/job = ai_api_cyborg_queue_plan(borg, get_turf(target), CALLBACK(src, PROC_REF(on_replanned)))
	if(istext(job))
		route_failure = job
		return FALSE
	route_job = job
	return TRUE

/// Takes the route found by the job started with start_replan, or ends the move with the reason.
/datum/ai_controller/ai_api_cyborg/proc/on_replanned(datum/ai_api_work/cyborg_route/job)
	if(route_job != job)
		return
	route_job = null
	var/datum/ai_api_cyborg_route/plan = job.result
	if(job.error_text || !plan || plan.refusal)
		fail_task(job.error_text || plan?.refusal || "The route could not be planned again.")
		return
	set_route_plan(plan)
	clear_blackboard_key(BB_API_BORG_MOVE_HOP)
	var/mob/living/silicon/robot/borg = get_borg()
	if(borg && plan.needs_thrusters())
		ai_api_cyborg_prepare_thrusters(borg)

/// Ends the move as failed with the text the composer makes from what blocks the way, found by a new search of the work subsystem. The composer is called with the blockage text, which is empty if it cannot be found.
/datum/ai_controller/ai_api_cyborg/proc/fail_after_blockage_search(datum/callback/composer)
	var/mob/living/silicon/robot/borg = get_borg()
	var/atom/target = blackboard[BB_API_BORG_MOVE_TARGET]
	if(!borg || QDELETED(target))
		fail_task(composer.Invoke(""))
		return
	cancel_route_job()
	var/job = ai_api_cyborg_queue_plan(borg, get_turf(target), CALLBACK(src, PROC_REF(on_blockage_found), composer))
	if(istext(job))
		fail_task(composer.Invoke(""))
		return
	route_job = job

/// Ends the move with the composed failure once the search for what blocks it is done.
/datum/ai_controller/ai_api_cyborg/proc/on_blockage_found(datum/callback/composer, datum/ai_api_work/cyborg_route/job)
	if(route_job != job)
		return
	route_job = null
	var/mob/living/silicon/robot/borg = get_borg()
	var/blockage = (job.error_text || !borg || !job.result) ? "" : ai_api_cyborg_blockage_text(borg, job.result)
	fail_task(composer.Invoke(blockage))

/// Returns the next hop along the planned route toward the point on it (the end of the route if null), or null if the route cannot go on (route_failure says why).
/datum/ai_controller/ai_api_cyborg/proc/get_path_hop(turf/point)
	var/mob/living/silicon/robot/borg = get_borg()
	var/turf/here = get_turf(borg)
	var/here_index = (here == route_start) ? 0 : route_path.Find(here)
	if(route_replan_needed || (!here_index && here != route_start))
		start_replan() // The new plan comes when the job is done; the cyborg waits meanwhile.
		return null
	var/end_index = point ? route_path.Find(point) : 0
	if(!end_index)
		end_index = length(route_path)
	end_index = min(end_index, here_index + AI_API_BORG_WAYPOINT_STEPS)
	if(end_index <= here_index)
		return null
	hop_walk_path = route_path.Copy(here_index + 1, end_index + 1)
	return route_path[end_index]

/// Returns the path to hand to the movement loop that walks to the target, if the target is the current hop of a planned stretch. Null otherwise.
/datum/ai_controller/ai_api_cyborg/proc/take_walk_path(atom/target)
	if(!hop_walk_path || blackboard[BB_API_BORG_MOVE_HOP] != target)
		return null
	return hop_walk_path.Copy()

/// Returns TRUE if the movement loop may not use the pathfinder through space: the running move does not plan to cross it.
/datum/ai_controller/ai_api_cyborg/proc/avoids_space()
	return task_kind == AI_API_BORG_TASK_MOVE && !route_uses_space

/// Moves the cyborg along its path, with the tiles of a planned route as the path of each hop. Otherwise the same as the pathfinding walk.
/datum/ai_movement/ai_api_walk
	max_pathing_attempts = 20

/datum/ai_movement/ai_api_walk/start_moving_towards(datum/ai_controller/controller, atom/current_movement_target, min_distance)
	. = ..()
	var/datum/ai_controller/ai_api_cyborg/borg_controller = controller
	var/datum/move_loop/loop = SSmove_manager.jps_move(controller.pawn,
		current_movement_target,
		controller.movement_delay,
		repath_delay = 0.5 SECONDS,
		max_path_length = AI_API_BORG_PATH_LENGTH,
		minimum_distance = controller.get_minimum_distance(),
		access = controller.get_access(),
		simulated_only = borg_controller.avoids_space(),
		subsystem = SSai_movement,
		extra_info = controller,
		initial_path = borg_controller.take_walk_path(current_movement_target),
	)
	RegisterSignal(loop, COMSIG_MOVELOOP_PREPROCESS_CHECK, PROC_REF(pre_move))
	RegisterSignal(loop, COMSIG_MOVELOOP_POSTPROCESS, PROC_REF(post_move))
	RegisterSignal(loop, COMSIG_MOVELOOP_JPS_REPATH, PROC_REF(repath_incoming))

/datum/ai_movement/ai_api_walk/proc/repath_incoming(datum/move_loop/has_target/jps/source)
	SIGNAL_HANDLER
	var/datum/ai_controller/controller = source.extra_info
	source.access = controller.get_access()
	source.minimum_distance = controller.get_minimum_distance()
