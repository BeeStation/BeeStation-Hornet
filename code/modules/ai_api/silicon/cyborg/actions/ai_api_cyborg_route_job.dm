/**
 * Route planning as work for the AI API work subsystem (see SSai_api_work): the same plans the cyborg always got, found a
 * few hundred tiles per tick instead of all at once.
 *
 * The job is a small state machine, each stage a resumable search: the way to the goal; if there is none, the transit
 * tube rides that get closer (one search each); then a search that ignores every obstacle, to name what stops the cyborg.
 * The result is the /datum/ai_api_cyborg_route plan, as ai_api_cyborg_plan_route used to return it.
 */
/datum/ai_api_work/cyborg_route
	/// The cyborg to plan for, also the owner of the job.
	var/mob/living/silicon/robot/borg
	/// The tile to walk to. Null for a reach-only job, which just finds every tile the cyborg can reach.
	var/turf/goal
	/// TRUE if the result is the finished search, not a plan.
	var/reach_only = FALSE
	/// Which stage the job is in (AI_API_BORG_JOB_*).
	var/stage = AI_API_BORG_JOB_START
	/// The plan being built, which is also the result.
	var/datum/ai_api_cyborg_route/plan
	/// The access the cyborg's doors are judged by.
	var/list/access
	/// What the walking search may walk through.
	var/flags = 0
	/// The search that is being stepped now.
	var/datum/ai_api_cyborg_search/search
	/// The walking search from the cyborg's own tile.
	var/datum/ai_api_cyborg_search/main
	/// The rides still to try: list(station, tile before it, end station, tile beside the end station).
	var/list/rides = list()
	/// The ride being searched from.
	var/list/current_ride
	/// The best ride found so far, with its onward search and where that search ends, and how close and how cheap it gets.
	var/list/best_ride
	var/datum/ai_api_cyborg_search/best_search
	var/turf/best_end
	var/best_distance = 0
	var/best_cost = INFINITY
	/// What the blocker search is for: the search it explains, the tile it starts from, the nearest tile that search reached, and whether it explains a tube ride.
	var/datum/ai_api_cyborg_search/explained_search
	var/turf/explained_from
	var/turf/explained_closest
	var/explains_tube = FALSE
	/// For an escape job: the tile to get away from, its areas, and how far away the cyborg must get. Null danger for a job that has a goal.
	var/turf/danger
	var/list/danger_areas
	var/escape_distance = 0

/datum/ai_api_work/cyborg_route/Destroy()
	borg = null
	goal = null
	danger = null
	danger_areas = null
	search = null
	main = null
	best_search = null
	explained_search = null
	return ..()

/datum/ai_api_work/cyborg_route/run_step()
	if(QDELETED(borg))
		error_text = "The cyborg is gone."
		return TRUE
	switch(stage)
		if(AI_API_BORG_JOB_START)
			return begin_route()
		if(AI_API_BORG_JOB_MAIN)
			return step_main()
		if(AI_API_BORG_JOB_TUBES)
			return step_tubes()
		if(AI_API_BORG_JOB_IDEAL)
			return step_ideal()
	return TRUE

/// Checks the start and the goal, and begins the walking search. Returns TRUE if the plan is already settled.
/datum/ai_api_work/cyborg_route/proc/begin_route()
	var/turf/start = get_turf(borg)
	plan = new
	plan.start = start
	result = plan
	if(!start || (goal && start.z != goal.z))
		plan.refusal = "No route: the destination is not on your level. Pick a place on your own level (cyborg_list_areas)."
		return TRUE
	if(start == goal)
		return TRUE
	var/goal_hazard = goal ? ai_api_cyborg_route_hazard(borg, goal) : null
	if(goal_hazard)
		plan.refusal = "Destination unsafe: [ai_api_cyborg_coordinate_text(goal)] is [goal_hazard]. Wait for it to clear (cyborg_look), or pick another place (cyborg_list_areas)."
		return TRUE
	access = ai_api_cyborg_access(borg)
	flags = AI_API_BORG_ROUTE_ASSISTED_DOORS | ai_api_cyborg_space_flags(borg)
	main = new
	main.begin(borg, start, goal, access, flags)
	if(danger)
		main.seek_escape(danger, danger_areas, escape_distance)
	stage = AI_API_BORG_JOB_MAIN
	return FALSE

/// Steps the walking search. When it ends, the plan is the way to the goal, or the partial plan the other stages work out.
/datum/ai_api_work/cyborg_route/proc/step_main()
	if(!main.advance(step_budget))
		return FALSE
	if(danger)
		return finish_escape()
	if(reach_only)
		result = main
		return TRUE
	plan.avoided_obstacle = main.avoided_obstacle
	if(main.reached_goal)
		plan.path = ai_api_cyborg_search_path(main, plan.start, goal)
		plan.finish(plan.start)
		return TRUE
	return begin_partial()

/// The escape search ended: the plan is the walk to the tile it chose, or a refusal that says what to try. Returns TRUE.
/datum/ai_api_work/cyborg_route/proc/finish_escape()
	if(!main.escape_to)
		plan.refusal = "No tile at least [escape_distance] tiles from [ai_api_cyborg_coordinate_text(danger)] can be reached from here. Try a smaller distance, open a door with cyborg_door_control, or ask your AI on binary for a way out."
		return TRUE
	goal = main.escape_to
	plan.avoided_obstacle = main.avoided_obstacle
	plan.path = ai_api_cyborg_search_path(main, plan.start, goal)
	plan.finish(plan.start)
	return TRUE

/// The goal cannot be walked to: tries the tube rides that start where the cyborg can walk, else explains the blockage.
/datum/ai_api_work/cyborg_route/proc/begin_partial()
	best_distance = ai_api_cyborg_squared_distance(ai_api_cyborg_closest_reached(main, plan.start, goal), goal)
	for(var/obj/structure/transit_tube/station/station as anything in ai_api_cyborg_tube_stations(plan.start.z))
		var/list/ride = ai_api_cyborg_tube_ride(station)
		if(ride && !isnull(main.cost[ride[2]]))
			rides += list(ride)
	if(!length(rides))
		return begin_explaining(main, plan.start, ai_api_cyborg_closest_reached(main, plan.start, goal), FALSE)
	stage = AI_API_BORG_JOB_TUBES
	return FALSE

/// Steps the search of the ride being tried, and starts the next ride's search when it ends. Returns TRUE if the plan is settled.
/datum/ai_api_work/cyborg_route/proc/step_tubes()
	if(!search)
		current_ride = rides[1]
		rides.Cut(1, 2)
		search = new
		search.begin(borg, current_ride[4], goal, access, flags)
	if(!search.advance(step_budget))
		return FALSE
	consider_ride(current_ride, search)
	search = null
	if(length(rides))
		return FALSE
	return finish_tubes()

/// Remembers the ride if it gets closer to the goal than the best so far, or as close for less.
/datum/ai_api_work/cyborg_route/proc/consider_ride(list/ride, datum/ai_api_cyborg_search/onward)
	var/turf/exit = ride[4]
	var/turf/end = onward.reached_goal ? goal : ai_api_cyborg_closest_reached(onward, exit, goal)
	var/distance = ai_api_cyborg_squared_distance(end, goal)
	var/total = main.cost[ride[2]] + AI_API_BORG_TUBE_STEP_COST + (onward.cost[end] || 0)
	if(distance > best_distance || (distance == best_distance && total >= best_cost))
		return
	best_distance = distance
	best_cost = total
	best_ride = ride
	best_search = onward
	best_end = end

/// Every ride was tried. Builds the plan of the best one, or explains the blockage of the walk if none helps. Returns TRUE if the plan is settled.
/datum/ai_api_work/cyborg_route/proc/finish_tubes()
	if(!best_ride)
		return begin_explaining(main, plan.start, ai_api_cyborg_closest_reached(main, plan.start, goal), FALSE)
	var/turf/start = plan.start
	var/turf/approach = best_ride[2]
	var/turf/exit = best_ride[4]
	var/list/before = ai_api_cyborg_search_path(main, start, approach)
	var/list/after = ai_api_cyborg_search_path(best_search, exit, best_end)
	plan.path = before + exit + after
	plan.legs = ai_api_cyborg_door_legs(start, before) + list(list(approach, best_ride[1], exit, best_ride[3])) + ai_api_cyborg_door_legs(exit, after)
	var/list/counted = ai_api_cyborg_count_space(plan.path)
	plan.space_steps = counted[1]
	plan.bare_space_steps = counted[2]
	plan.fire_tiles = ai_api_cyborg_fire_tiles(plan.path)
	plan.tube_from = best_ride[1]
	plan.tube_to = best_ride[3]
	if(best_end == goal)
		return TRUE
	plan.partial_to = best_end
	plan.short_by = get_dist(best_end, goal)
	return begin_explaining(best_search, exit, best_end, TRUE)

/// Begins the search that ignores every obstacle, to name what stops the cyborg from getting past the closest tile the given search reached.
/datum/ai_api_work/cyborg_route/proc/begin_explaining(datum/ai_api_cyborg_search/reached, turf/from, turf/closest, for_tube)
	explained_search = reached
	explained_from = from
	explained_closest = closest
	explains_tube = for_tube
	search = new
	search.begin(borg, from, goal, access, AI_API_BORG_ROUTE_ALL_DOORS | AI_API_BORG_ROUTE_HAZARDS | AI_API_BORG_ROUTE_SPACE_ANY | AI_API_BORG_ROUTE_IGNORE_OBSTACLES)
	stage = AI_API_BORG_JOB_IDEAL
	return FALSE

/// Steps the unhindered search, then writes the blocker into the plan. Returns TRUE when it is done.
/datum/ai_api_work/cyborg_route/proc/step_ideal()
	if(!search.advance(step_budget))
		return FALSE
	var/blocker = ai_api_cyborg_describe_blocker(borg, search, explained_search, explained_from, goal, access, explained_closest)
	plan.blocker = blocker
	if(explains_tube)
		return TRUE
	var/turf/start = plan.start
	if(explained_closest == start)
		plan.refusal = "You cannot get any closer to [ai_api_cyborg_coordinate_text(goal)] by walking from here. Blocked by: [blocker]"
		return TRUE
	plan.path = ai_api_cyborg_search_path(main, start, explained_closest)
	plan.partial_to = explained_closest
	plan.short_by = get_dist(explained_closest, goal)
	plan.finish(start)
	return TRUE

/// Queues a route job for the cyborg. Returns the job, or an error text if the owner has too many jobs or the queue is full. on_done is called with the job: read its result (the plan) unless its error_text is set.
/proc/ai_api_cyborg_queue_plan(mob/living/silicon/robot/borg, turf/goal, datum/callback/on_done, reach_only = FALSE)
	var/datum/ai_api_work/cyborg_route/job = new
	job.owner = borg
	job.borg = borg
	job.goal = goal
	job.reach_only = reach_only
	job.on_done = on_done
	var/queued = SSai_api_work.queue_work(job)
	if(queued != TRUE)
		qdel(job)
		return queued
	return job

/// Queues a job that finds the nearest reachable tile at least distance tiles from the danger, preferring one outside the danger's areas, and may cross fire to get there. Returns the job, or an error text.
/proc/ai_api_cyborg_queue_escape(mob/living/silicon/robot/borg, turf/danger, list/danger_areas, distance, datum/callback/on_done)
	var/datum/ai_api_work/cyborg_route/job = new
	job.owner = borg
	job.borg = borg
	job.danger = danger
	job.danger_areas = danger_areas
	job.escape_distance = distance
	job.on_done = on_done
	var/queued = SSai_api_work.queue_work(job)
	if(queued != TRUE)
		qdel(job)
		return queued
	return job

/// Cancels the route jobs of the cyborg without telling anyone: a new order replaces them.
/proc/ai_api_cyborg_cancel_plans(mob/living/silicon/robot/borg)
	SSai_api_work.cancel_for(borg, TRUE)

/// Queues a route job whose end is told to the model as an event: continuation is called with the plan and returns the text to tell, or null to say nothing. Returns TRUE, or an error text.
/proc/ai_api_cyborg_plan_then(mob/living/silicon/robot/borg, turf/goal, datum/callback/continuation)
	var/job = ai_api_cyborg_queue_plan(borg, goal, CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_cyborg_plan_finished), continuation))
	return istext(job) ? job : TRUE

/// Like ai_api_cyborg_plan_then, for an escape from the danger (see ai_api_cyborg_queue_escape). Returns TRUE, or an error text.
/proc/ai_api_cyborg_escape_then(mob/living/silicon/robot/borg, turf/danger, list/danger_areas, distance, datum/callback/continuation)
	var/job = ai_api_cyborg_queue_escape(borg, danger, danger_areas, distance, CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_cyborg_plan_finished), continuation))
	return istext(job) ? job : TRUE

/// Runs the continuation of ai_api_cyborg_plan_then with the finished plan and tells the cyborg's brain what it returns.
/proc/ai_api_cyborg_plan_finished(datum/callback/continuation, datum/ai_api_work/cyborg_route/job)
	var/mob/living/silicon/robot/borg = job.borg
	if(QDELETED(borg))
		return
	var/text = job.error_text ? "The route search failed: [job.error_text] Try again." : continuation.Invoke(job.result)
	if(text)
		ai_api_cyborg_task_finished(borg, text)

/// Waits while the route of the running move is planned again. Not a step of the move: it never ends the task.
/datum/ai_behavior/ai_api_borg_task/route_wait
	behavior_flags = AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION

/datum/ai_behavior/ai_api_borg_task/route_wait/setup(datum/ai_controller/controller, target_key)
	return TRUE

/datum/ai_behavior/ai_api_borg_task/route_wait/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	return AI_BEHAVIOR_DELAY

/datum/ai_behavior/ai_api_borg_task/route_wait/finish_action(datum/ai_controller/controller, succeeded, target_key)
	return
