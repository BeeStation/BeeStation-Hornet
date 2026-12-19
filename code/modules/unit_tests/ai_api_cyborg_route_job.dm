/// Test helper: plans the route as a job and drives it to its end, as the work subsystem would over several ticks. Returns the plan.
/proc/ai_api_test_plan_route(mob/living/silicon/robot/borg, turf/goal)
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
