/// Test helper: plans the route as a job and drives it to its end, as the work subsystem would over several ticks. Returns the plan.
/proc/ai_api_test_plan_route(mob/living/silicon/robot/borg, turf/goal)
	RETURN_TYPE(/datum/ai_api_cyborg_route)
	var/datum/ai_api_work/cyborg_route/job = new
	job.owner = borg
	job.borg = borg
	job.goal = goal
	SSai_api_work.run_to_completion(job)
	return job.result

/// Test helper: drives every queued job to its end and finishes it, so the callbacks of tools run.
/proc/ai_api_test_finish_queued_plans()
	for(var/datum/ai_api_work/work as anything in SSai_api_work.queue.Copy())
		SSai_api_work.run_to_completion(work)

/// A job that counts its steps, for testing the subsystem.
/datum/ai_api_work/test_counter
	/// How many steps it has run.
	var/steps = 0
	/// How many steps it takes to finish.
	var/needed = 3

/datum/ai_api_work/test_counter/run_step()
	steps++
	return steps >= needed

/// The route search is resumable: one small step does not finish a long route, and later steps do, with the same plan as before.
/datum/unit_test/ai_api_cyborg_route_job

/datum/unit_test/ai_api_cyborg_route_job/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/turf/goal = run_loc_floor_top_right
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)
	var/datum/ai_api_work/cyborg_route/job = new
	job.owner = borg
	job.borg = borg
	job.goal = goal
	job.step_budget = 1
	TEST_ASSERT(get_dist(origin, goal) > 1, "The premise: the goal is more than a step away.")
	TEST_ASSERT(!job.run_step(), "The first step only sets the search up.")
	TEST_ASSERT(!job.run_step(), "One tile of search must not finish a route to a goal [get_dist(origin, goal)] tiles away.")
	var/finished = FALSE
	for(var/step in 1 to AI_API_WORK_TEST_MAX_STEPS)
		if(job.run_step())
			finished = TRUE
			break
	TEST_ASSERT(finished, "Later steps must finish the search.")
	var/datum/ai_api_cyborg_route/plan = job.result
	TEST_ASSERT(plan && !plan.refusal && length(plan.path), "The finished job must hold a plan with a path.")
	TEST_ASSERT_EQUAL(plan.path[length(plan.path)], goal, "The plan must end at the goal.")
	TEST_ASSERT_EQUAL(length(plan.path), length(ai_api_test_plan_route(borg, goal).path), "A tiny budget must give the same plan as a big one.")

/// The subsystem counts jobs per owner, refuses too many, calls on_done, and a replaced job is cancelled without a word.
/datum/unit_test/ai_api_work_queue

/datum/unit_test/ai_api_work_queue/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/list/jobs = list()
	for(var/index in 1 to AI_API_WORK_MAX_PER_OWNER)
		var/datum/ai_api_work/test_counter/job = new
		job.owner = borg
		jobs += job
		TEST_ASSERT_EQUAL(SSai_api_work.queue_work(job), TRUE, "Jobs under the limit must be queued.")
	var/datum/ai_api_work/test_counter/extra = new
	extra.owner = borg
	var/refusal = SSai_api_work.queue_work(extra)
	TEST_ASSERT(istext(refusal) && findtext(refusal, "cancel"), "A job over the limit must be refused with what to do: [refusal]")
	var/datum/ai_api_work/test_counter/first = jobs[1]
	first.on_done = CALLBACK(src, PROC_REF(note_done))
	SSai_api_work.cancel_for(borg, TRUE)
	TEST_ASSERT_EQUAL(SSai_api_work.count_for(borg), 0, "Cancelling for the owner must empty its jobs.")
	TEST_ASSERT(!told, "A silent cancel must not call on_done.")
	var/datum/ai_api_work/test_counter/runner = new
	runner.owner = borg
	runner.on_done = CALLBACK(src, PROC_REF(note_done))
	SSai_api_work.queue_work(runner)
	TEST_ASSERT(SSai_api_work.run_to_completion(runner), "A job must finish within the bounded steps.")
	TEST_ASSERT_EQUAL(runner.steps, runner.needed, "The job must have run its steps.")
	TEST_ASSERT(told, "A finished job must call on_done.")

/// Set when a job told it was done.
/datum/unit_test/ai_api_work_queue/var/told = FALSE

/// Called by a finished test job.
/datum/unit_test/ai_api_work_queue/proc/note_done(datum/ai_api_work/work)
	told = TRUE

/// A burning tile on the only way is crossed and named; with another way round, the route goes round it.
/datum/unit_test/ai_api_cyborg_route_fire

/datum/unit_test/ai_api_cyborg_route_fire/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/turf/far_corner = run_loc_floor_top_right
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)
	var/turf/fire_turf = get_step(origin, EAST)
	var/turf/goal = get_step(fire_turf, EAST)
	allocate(/obj/effect/hotspot, fire_turf)
	TEST_ASSERT(ai_api_cyborg_tile_on_fire(fire_turf), "The premise: the tile is on fire.")
	var/datum/ai_api_cyborg_route/plan = ai_api_test_plan_route(borg, goal)
	TEST_ASSERT(!(fire_turf in plan.path), "With a way round, the route must not cross the fire.")
	TEST_ASSERT(!length(plan.fire_tiles), "A route round the fire must not claim to cross it.")
	check_only_way(borg, origin, far_corner, fire_turf)

/// Seals the column holding the fire with flaps but for the fire's own tile: the fire is then the only way, and the route crosses it and says so.
/datum/unit_test/ai_api_cyborg_route_fire/proc/check_only_way(mob/living/silicon/robot/borg, turf/origin, turf/far_corner, turf/fire_turf)
	for(var/row_y in origin.y to far_corner.y)
		var/turf/column_turf = locate(fire_turf.x, row_y, origin.z)
		if(column_turf != fire_turf && !(locate(/obj/structure/plasticflaps) in column_turf))
			allocate(/obj/structure/plasticflaps, column_turf)
	var/turf/goal = get_step(fire_turf, EAST)
	var/datum/ai_api_cyborg_route/plan = ai_api_test_plan_route(borg, goal)
	TEST_ASSERT(!plan.refusal, "A fire on the only way must not refuse the route: [plan.refusal]")
	TEST_ASSERT(fire_turf in plan.path, "The route must cross the fire when it is the only way.")
	TEST_ASSERT(findtext(plan.describe_crossings(), "Crosses fire at ([fire_turf.x],[fire_turf.y])"), "The route text must say where it crosses fire: [plan.describe_crossings()]")

/// An escape search finds the nearest tile far enough from the danger, by the shortest walk.
/datum/unit_test/ai_api_cyborg_flee_route

/datum/unit_test/ai_api_cyborg_flee_route/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, origin)
	var/distance = max(2, get_dist(origin, run_loc_floor_top_right) - 1)
	var/datum/ai_api_work/cyborg_route/job = new
	job.owner = borg
	job.borg = borg
	job.danger = origin
	job.danger_areas = list(get_area(origin))
	job.escape_distance = distance
	SSai_api_work.run_to_completion(job)
	var/datum/ai_api_cyborg_route/plan = job.result
	TEST_ASSERT(plan && !plan.refusal && length(plan.path), "An escape in an open room must find a way: [plan?.refusal]")
	var/turf/refuge = plan.path[length(plan.path)]
	TEST_ASSERT(get_dist(refuge, origin) >= distance, "The refuge must be at least [distance] tiles from the danger.")
	TEST_ASSERT_EQUAL(length(plan.path), distance, "The refuge must be the nearest tile that far away, [distance] steps in an open room.")
	var/datum/ai_api_work/cyborg_route/hopeless = new
	hopeless.owner = borg
	hopeless.borg = borg
	hopeless.danger = origin
	hopeless.danger_areas = list(get_area(origin))
	hopeless.escape_distance = AI_API_BORG_ESCAPE_MAX_DISTANCE * 4
	SSai_api_work.run_to_completion(hopeless)
	var/datum/ai_api_cyborg_route/refused = hopeless.result
	TEST_ASSERT(refused?.refusal && findtext(refused.refusal, "smaller distance"), "No tile far enough must be refused with what to try: [refused?.refusal]")

/// A wait is refused while events are unread, and ends early, naming the kind, when a new one arrives.
/datum/unit_test/ai_api_cyborg_wait_interrupt

/datum/unit_test/ai_api_cyborg_wait_interrupt/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg/brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = borg
	borg.ai_api_brain = brain
	var/datum/ai_api_tool/borg_action/wait/tool = allocate(/datum/ai_api_tool/borg_action/wait)
	add_event(brain, AI_API_EVENT_TOOL_DONE)
	var/datum/ai_api_tool_result/refused = tool.execute(brain, list("seconds" = 5))
	TEST_ASSERT(refused.is_error && findtext(refused.text, "1 unread event") && findtext(refused.text, AI_API_EVENT_TOOL_DONE), "A wait with an unread event must be refused, naming it: [refused.text]")
	brain.events.Cut()
	addtimer(CALLBACK(src, PROC_REF(add_event), brain, AI_API_EVENT_DAMAGE), 1 SECONDS)
	var/started = world.time
	var/datum/ai_api_tool_result/interrupted = tool.execute(brain, list("seconds" = 20))
	TEST_ASSERT(!interrupted.is_error && findtext(interrupted.text, "Interrupted") && findtext(interrupted.text, AI_API_EVENT_DAMAGE), "A new event must end the wait and be named: [interrupted.text]")
	TEST_ASSERT(world.time - started < 10 SECONDS, "The wait must end soon after the event, not run to its end.")

/// Queues an event of the kind on the brain without starting any request.
/datum/unit_test/ai_api_cyborg_wait_interrupt/proc/add_event(datum/ai_api_brain/brain, kind)
	var/datum/ai_api_event/event = new
	event.kind = kind
	brain.events += event
