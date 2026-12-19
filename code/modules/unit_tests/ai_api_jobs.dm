/// Name of the cyborg the job tests hand jobs to.
#define AI_API_JOBS_TEST_CYBORG "Jobtest Cyborg"
/// Name of the person the game checks watch.
#define AI_API_JOBS_TEST_PERSON "Quillon Jobtest"

/// An AI with a brain, a cyborg of it with a brain, and the tools. Subtypes are the tests.
/datum/unit_test/ai_api_jobs_base
	abstract_type = /datum/unit_test/ai_api_jobs_base
	/// The AI mob.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/ai_brain
	/// The cyborg, one of the AI's.
	var/mob/living/silicon/robot/cyborg
	/// The brain that plays the cyborg.
	var/datum/ai_api_brain/cyborg/cyborg_brain
	/// The job tool.
	var/datum/ai_api_tool/job/job_tool
	/// The assign_job tool.
	var/datum/ai_api_tool/job/assign/assign_tool

/datum/unit_test/ai_api_jobs_base/Run()
	ai = allocate_ai_api_test_ai()
	ai_brain = allocate(/datum/ai_api_brain/ai)
	ai_brain.pawn = ai
	ai.ai_api_brain = ai_brain
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	cyborg.real_name = AI_API_JOBS_TEST_CYBORG
	cyborg_brain = allocate(/datum/ai_api_brain/cyborg)
	cyborg_brain.pawn = cyborg
	cyborg.ai_api_brain = cyborg_brain
	cyborg.set_connected_ai(ai)
	job_tool = allocate(/datum/ai_api_tool/job)
	assign_tool = allocate(/datum/ai_api_tool/job/assign)

/datum/unit_test/ai_api_jobs_base/Destroy()
	if(cyborg)
		if(!QDELETED(ai) && ai.connected_robots)
			cyborg.set_connected_ai(null)
		else
			cyborg.connected_ai = null // The AI is going: there is nothing to unlink from.
	ai?.ai_api_brain = null
	cyborg?.ai_api_brain = null
	ai_brain?.pawn = null
	cyborg_brain?.pawn = null
	if(ai_brain)
		QDEL_NULL(ai_brain.jobs)
	if(cyborg_brain)
		QDEL_NULL(cyborg_brain.jobs)
	return ..()

/// Runs the job tool for a brain with the action and arguments, and returns the result.
/datum/unit_test/ai_api_jobs_base/proc/run_job(datum/ai_api_brain/silicon/brain, action, list/extra)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/list/input = list("action" = action)
	if(extra)
		input += extra
	return job_tool.execute(brain, input)

/// Opens a plain job for the brain through the tool and returns the job.
/datum/unit_test/ai_api_jobs_base/proc/open_job_for(datum/ai_api_brain/silicon/brain, list/extra)
	var/list/input = list("goal" = "Get the test person to Medbay", "done_when" = "The test person is in Medbay")
	if(extra)
		input += extra
	var/datum/ai_api_tool_result/result = run_job(brain, AI_API_JOB_ACTION_START, input)
	TEST_ASSERT(!result.is_error, "Opening a job failed: [result.text]")
	return brain.get_jobs().jobs[length(brain.get_jobs().jobs)]

/// Returns the events of a kind the brain has queued.
/datum/unit_test/ai_api_jobs_base/proc/events_of(datum/ai_api_brain/brain, kind)
	var/list/found = list()
	for(var/datum/ai_api_event/event as anything in brain.events)
		if(event.kind == kind)
			found += event
	return found

/// Makes a ping due and runs the job's pass.
/datum/unit_test/ai_api_jobs_base/proc/ping(datum/ai_api_job/job)
	job.next_ping = 0
	job.run_pass()

/// Checks opening, progress, steps, completing, failing and listing.
/datum/unit_test/ai_api_jobs_base/lifecycle

/datum/unit_test/ai_api_jobs_base/lifecycle/Run()
	. = ..()
	var/datum/ai_api_tool_result/result = run_job(ai_brain, AI_API_JOB_ACTION_START, list("goal" = "x"))
	TEST_ASSERT(result.is_error && findtext(result.text, "done_when"), "A job without done_when must be refused, naming the argument.")
	var/datum/ai_api_job/job = open_job_for(ai_brain, list("steps" = list("Walk to Medbay", "Open the sleeper"), "check_every" = 60))
	TEST_ASSERT_EQUAL(job.get_tag(), "#[job.id]", "The tag is the id with a hash.")
	TEST_ASSERT(findtext(job.id, "J"), "Job ids look like J1.")
	TEST_ASSERT_EQUAL(job.current_step, 1, "A job with steps starts on the first.")
	TEST_ASSERT_EQUAL(job.check_every, 60 SECONDS, "check_every is in seconds.")
	result = run_job(ai_brain, AI_API_JOB_ACTION_PROGRESS, list("id" = job.get_tag(), "step_done" = TRUE, "note" = "He is walking"))
	TEST_ASSERT(!result.is_error, "Finishing a step failed: [result.text]")
	TEST_ASSERT_EQUAL(job.current_step, 2, "A finished step moves to the next.")
	TEST_ASSERT_EQUAL(job.get_last_note(), "He is walking", "The note is kept.")
	result = run_job(ai_brain, AI_API_JOB_ACTION_PROGRESS, list("id" = job.id))
	TEST_ASSERT(result.is_error, "Progress with nothing to record must be refused.")
	result = run_job(ai_brain, AI_API_JOB_ACTION_COMPLETE, list("id" = "J9999", "result" = "done"))
	TEST_ASSERT(result.is_error && findtext(result.text, job.get_tag()), "An unknown id must be refused and the open ids named.")
	result = run_job(ai_brain, AI_API_JOB_ACTION_COMPLETE, list("id" = job.id))
	TEST_ASSERT(result.is_error, "Completing without a result must be refused.")
	TEST_ASSERT(findtext(ai_brain.get_jobs_section(), job.get_tag()), "An open job shows in the context section.")
	result = run_job(ai_brain, AI_API_JOB_ACTION_COMPLETE, list("id" = job.id, "result" = "Looked: he is in the sleeper"))
	TEST_ASSERT(!result.is_error, "Completing failed: [result.text]")
	TEST_ASSERT_EQUAL(job.status, AI_API_JOB_COMPLETED, "The job must be completed.")
	TEST_ASSERT_EQUAL(ai_brain.get_jobs_section(), "", "A closed job leaves the context section.")
	var/datum/ai_api_job/second = open_job_for(ai_brain)
	run_job(ai_brain, AI_API_JOB_ACTION_FAIL, list("id" = second.id, "reason" = "He fled"))
	TEST_ASSERT_EQUAL(second.status, AI_API_JOB_FAILED, "A failed job must say so.")
	var/datum/ai_api_tool_result/listing = run_job(ai_brain, AI_API_JOB_ACTION_LIST)
	TEST_ASSERT(findtext(listing.text, "completed") && findtext(listing.text, "He fled"), "The list shows closed jobs with their result.")
	for(var/i in 1 to AI_API_JOB_MAX_OPEN)
		open_job_for(ai_brain)
	result = run_job(ai_brain, AI_API_JOB_ACTION_START, list("goal" = "one too many", "done_when" = "never"))
	TEST_ASSERT(result.is_error, "A brain with the most open jobs must be refused another.")

/// Checks pings, their priority and the escalation after three unanswered pings.
/datum/unit_test/ai_api_jobs_base/pings

/datum/unit_test/ai_api_jobs_base/pings/Run()
	. = ..()
	var/datum/ai_api_job/job = open_job_for(ai_brain, list("steps" = list("Walk there")))
	job.run_pass()
	TEST_ASSERT(!length(ai_brain.events), "A job must not ping before check_every.")
	ping(job)
	var/list/pings = events_of(ai_brain, AI_API_EVENT_JOB_PING)
	TEST_ASSERT_EQUAL(length(pings), 1, "A due job pings once.")
	var/datum/ai_api_event/first = pings[1]
	TEST_ASSERT_EQUAL(first.priority, AI_API_PRIORITY_LOW, "A ping is low priority.")
	TEST_ASSERT(findtext(first.text, job.get_tag()) && findtext(first.text, "Done when") && findtext(first.text, "Walk there"), "The ping names the job, what done means and the step.")
	ping(job)
	ping(job)
	TEST_ASSERT_EQUAL(length(events_of(ai_brain, AI_API_EVENT_JOB_PING)), AI_API_JOB_ESCALATE_AFTER, "The first pings are low priority pings.")
	TEST_ASSERT_EQUAL(length(events_of(ai_brain, AI_API_EVENT_JOB_OVERDUE)), 0, "Nothing escalates before the limit.")
	ping(job)
	var/list/overdue = events_of(ai_brain, AI_API_EVENT_JOB_OVERDUE)
	TEST_ASSERT_EQUAL(length(overdue), 1, "The ping after the limit escalates.")
	var/datum/ai_api_event/escalated = overdue[1]
	TEST_ASSERT_EQUAL(escalated.priority, AI_API_PRIORITY_NORMAL, "An escalated ping is normal priority.")
	run_job(ai_brain, AI_API_JOB_ACTION_PROGRESS, list("id" = job.id, "note" = "Moving"))
	TEST_ASSERT_EQUAL(job.unanswered_pings, 0, "Progress starts the count over.")
	ping(job)
	TEST_ASSERT_EQUAL(length(events_of(ai_brain, AI_API_EVENT_JOB_OVERDUE)), 1, "After progress the next ping is low priority again.")

/// Checks snoozing: range, silence, the context mark and waking.
/datum/unit_test/ai_api_jobs_base/snooze

/datum/unit_test/ai_api_jobs_base/snooze/Run()
	. = ..()
	var/datum/ai_api_job/job = open_job_for(ai_brain)
	TEST_ASSERT(run_job(ai_brain, AI_API_JOB_ACTION_SNOOZE, list("id" = job.id, "seconds" = AI_API_JOB_MIN_SNOOZE_SECONDS - 1)).is_error, "A snooze under the minimum must be refused.")
	TEST_ASSERT(run_job(ai_brain, AI_API_JOB_ACTION_SNOOZE, list("id" = job.id, "seconds" = AI_API_JOB_MAX_SNOOZE_SECONDS + 1)).is_error, "A snooze over the maximum must be refused.")
	var/datum/ai_api_tool_result/result = run_job(ai_brain, AI_API_JOB_ACTION_SNOOZE, list("id" = job.id, "seconds" = AI_API_JOB_MIN_SNOOZE_SECONDS))
	TEST_ASSERT(!result.is_error, "Snoozing failed: [result.text]")
	TEST_ASSERT(job.is_snoozed(), "The job is snoozed.")
	ping(job)
	TEST_ASSERT_EQUAL(length(events_of(ai_brain, AI_API_EVENT_JOB_PING)), 0, "A snoozed job does not ping.")
	TEST_ASSERT(findtext(ai_brain.get_jobs_section(), "snoozed until"), "A snoozed job stays in the context, marked.")
	job.wake()
	TEST_ASSERT(!job.is_snoozed(), "Waking ends the snooze.")

/// Checks that each game check closes its job on its own, with an event.
/datum/unit_test/ai_api_jobs_base/game_checks
	/// The person the checks watch.
	var/mob/living/carbon/human/person

/datum/unit_test/ai_api_jobs_base/game_checks/Run()
	. = ..()
	person = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	person.real_name = AI_API_JOBS_TEST_PERSON
	person.name = AI_API_JOBS_TEST_PERSON
	check_sleeper()
	check_health()
	check_door()
	check_bad_input()

/// A person in a sleeper closes a person_in_sleeper job.
/datum/unit_test/ai_api_jobs_base/game_checks/proc/check_sleeper()
	var/datum/ai_api_job/job = open_job_for(ai_brain, list("check" = list("kind" = AI_API_JOB_CHECK_SLEEPER, "target" = AI_API_JOBS_TEST_PERSON)))
	TEST_ASSERT_NOTNULL(job.check, "The job must carry the check.")
	job.run_pass()
	TEST_ASSERT(job.is_open(), "Nobody is in a sleeper yet.")
	var/obj/machinery/sleeper/sleeper = allocate(/obj/machinery/sleeper, get_step(run_loc_floor_bottom_left, NORTH))
	person.forceMove(sleeper)
	job.check.next_run = 0
	job.run_pass()
	TEST_ASSERT_EQUAL(job.status, AI_API_JOB_COMPLETED, "The game must close the job when the person is in a sleeper.")
	TEST_ASSERT_EQUAL(length(events_of(ai_brain, AI_API_EVENT_JOB_CLOSED)), 1, "The owner must be told the game closed it.")
	person.forceMove(run_loc_floor_bottom_left)

/// Health above a percentage closes a person_health_above job.
/datum/unit_test/ai_api_jobs_base/game_checks/proc/check_health()
	person.adjustBruteLoss(70)
	var/datum/ai_api_job/job = open_job_for(ai_brain, list("check" = list("kind" = AI_API_JOB_CHECK_HEALTH, "target" = AI_API_JOBS_TEST_PERSON, "percent" = 50)))
	job.run_pass()
	TEST_ASSERT(job.is_open(), "A badly hurt person is not above 50% health.")
	TEST_ASSERT(run_job(ai_brain, AI_API_JOB_ACTION_COMPLETE, list("id" = job.id, "result" = "He looks fine")).is_error, "Completing by hand must be refused while the game's check fails.")
	person.adjustBruteLoss(-70)
	job.check.next_run = 0
	job.run_pass()
	TEST_ASSERT_EQUAL(job.status, AI_API_JOB_COMPLETED, "The game must close the job once health is above the line.")

/// A bolted airlock closes a door_bolted job.
/datum/unit_test/ai_api_jobs_base/game_checks/proc/check_door()
	var/obj/machinery/door/airlock/airlock = allocate(/obj/machinery/door/airlock, get_step(run_loc_floor_bottom_left, EAST))
	var/datum/ai_api_job/job = open_job_for(ai_brain, list("check" = list("kind" = AI_API_JOB_CHECK_BOLTED, "target" = "[airlock.x],[airlock.y]")))
	job.run_pass()
	TEST_ASSERT(job.is_open(), "An unbolted airlock does not close the job.")
	airlock.locked = TRUE
	job.check.next_run = 0
	job.run_pass()
	TEST_ASSERT_EQUAL(job.status, AI_API_JOB_COMPLETED, "The game must close the job once the airlock is bolted.")

/// Bad targets and kinds are refused with a usable error, and a deleted target fails the job.
/datum/unit_test/ai_api_jobs_base/game_checks/proc/check_bad_input()
	var/datum/ai_api_tool_result/result = run_job(ai_brain, AI_API_JOB_ACTION_START, list("goal" = "g", "done_when" = "d", "check" = list("kind" = "person_is_happy")))
	TEST_ASSERT(result.is_error && findtext(result.text, AI_API_JOB_CHECK_SLEEPER), "An unknown kind must be refused, naming the kinds.")
	result = run_job(ai_brain, AI_API_JOB_ACTION_START, list("goal" = "g", "done_when" = "d", "check" = list("kind" = AI_API_JOB_CHECK_SLEEPER, "target" = "Nobody Atall")))
	TEST_ASSERT(result.is_error && findtext(result.text, "Nobody is called"), "An unknown person must be refused.")
	result = run_job(ai_brain, AI_API_JOB_ACTION_START, list("goal" = "g", "done_when" = "d", "check" = list("kind" = AI_API_JOB_CHECK_HEALTH, "target" = AI_API_JOBS_TEST_PERSON, "percent" = 0)))
	TEST_ASSERT(result.is_error && findtext(result.text, "percent"), "A percent out of range must be refused.")
	var/datum/ai_api_job/job = open_job_for(ai_brain, list("check" = list("kind" = AI_API_JOB_CHECK_SLEEPER, "target" = AI_API_JOBS_TEST_PERSON)))
	qdel(person)
	job.check.next_run = 0
	job.run_pass()
	TEST_ASSERT_EQUAL(job.status, AI_API_JOB_FAILED, "A job whose person is gone must fail.")
	for(var/kind in ai_api_job_check_kinds())
		var/datum/ai_api_job_check/check = ai_api_make_job_check(kind)
		TEST_ASSERT(check?.kind == kind && length(check.help), "Check [kind] needs a kind and a usage line.")
		qdel(check)

/// Checks assigning a job to a cyborg: its pings, the closing event, and the refusals.
/datum/unit_test/ai_api_jobs_base/assignment

/datum/unit_test/ai_api_jobs_base/assignment/Run()
	. = ..()
	var/datum/ai_api_tool_result/result = assign_tool.execute(ai_brain, list("cyborg" = "Nobody Borg", "goal" = "g", "done_when" = "d"))
	TEST_ASSERT(result.is_error && findtext(result.text, "cyborg_list"), "An unknown cyborg must be refused and the AI pointed at cyborg_list.")
	result = assign_tool.execute(cyborg_brain, list("cyborg" = cyborg.real_name, "goal" = "g", "done_when" = "d"))
	TEST_ASSERT(result.is_error, "Only an AI may assign jobs.")
	cyborg.ai_api_brain = null
	result = assign_tool.execute(ai_brain, list("cyborg" = cyborg.real_name, "goal" = "g", "done_when" = "d"))
	TEST_ASSERT(result.is_error && findtext(result.text, "Binary"), "A cyborg without a brain must be refused, pointing at Binary: [result.text]")
	cyborg.ai_api_brain = cyborg_brain
	result = assign_tool.execute(ai_brain, list("cyborg" = "jobtest", "goal" = "Weld the breach at 100,100", "done_when" = "The breach is sealed", "check_every" = 60))
	TEST_ASSERT(!result.is_error, "Assigning failed: [result.text]")
	var/datum/ai_api_job/job = cyborg_brain.get_jobs().jobs[1]
	TEST_ASSERT_EQUAL(job.get_assignee(), cyborg_brain, "The cyborg does the job.")
	TEST_ASSERT_EQUAL(job.get_owner(), ai_brain, "The AI owns the job.")
	TEST_ASSERT(job in ai_brain.get_jobs().delegated, "The AI lists the job it handed out.")
	TEST_ASSERT_EQUAL(length(events_of(cyborg_brain, AI_API_EVENT_JOB_NEW)), 1, "The cyborg is told at once.")
	ping(job)
	var/list/pings = events_of(cyborg_brain, AI_API_EVENT_JOB_PING)
	TEST_ASSERT_EQUAL(length(pings), 1, "The ping goes to the cyborg.")
	var/datum/ai_api_event/ping_event = pings[1]
	TEST_ASSERT(findtext(ping_event.text, "ask_ai"), "The cyborg's ping says to call ask_ai only when completely stuck.")
	TEST_ASSERT_EQUAL(length(events_of(ai_brain, AI_API_EVENT_JOB_PING)), 0, "The AI is not pinged for the cyborg's job.")
	result = run_job(ai_brain, AI_API_JOB_ACTION_PROGRESS, list("id" = job.id, "note" = "x"))
	TEST_ASSERT(result.is_error, "The AI cannot report progress on the cyborg's behalf.")
	result = run_job(cyborg_brain, AI_API_JOB_ACTION_COMPLETE, list("id" = job.id, "result" = "Welded and checked"))
	TEST_ASSERT(!result.is_error, "The cyborg completing failed: [result.text]")
	var/list/closed = events_of(ai_brain, AI_API_EVENT_JOB_CLOSED)
	TEST_ASSERT_EQUAL(length(closed), 1, "The AI hears once that the cyborg closed it.")
	var/datum/ai_api_event/closed_event = closed[1]
	TEST_ASSERT(findtext(closed_event.text, "completed") && findtext(closed_event.text, "Welded and checked"), "The event carries the result.")
	TEST_ASSERT_EQUAL(length(ai_brain.get_jobs().delegated), 0, "A closed job leaves the AI's handed-out list.")

/// Checks ask_ai reaches the AI as a normal event naming the cyborg's jobs.
/datum/unit_test/ai_api_jobs_base/ask_ai

/datum/unit_test/ai_api_jobs_base/ask_ai/Run()
	. = ..()
	var/datum/ai_api_tool/ask_ai/tool = allocate(/datum/ai_api_tool/ask_ai)
	TEST_ASSERT(tool.execute(cyborg_brain, list()).is_error, "ask_ai without a reason must be refused.")
	assign_tool.execute(ai_brain, list("cyborg" = cyborg.real_name, "goal" = "Weld", "done_when" = "Welded"))
	var/datum/ai_api_tool_result/result = tool.execute(cyborg_brain, list("reason" = "The door is bolted and I have no access"))
	TEST_ASSERT(!result.is_error, "ask_ai failed: [result.text]")
	var/list/asks = events_of(ai_brain, AI_API_EVENT_ASK_AI)
	TEST_ASSERT_EQUAL(length(asks), 1, "The AI gets one ask event.")
	var/datum/ai_api_event/ask_event = asks[1]
	TEST_ASSERT_EQUAL(ask_event.priority, AI_API_PRIORITY_NORMAL, "ask_ai reaches the AI at normal priority.")
	TEST_ASSERT(findtext(ask_event.text, cyborg.real_name) && findtext(ask_event.text, "bolted"), "The event names the cyborg and the problem.")

/// Checks the round clock line and the time pressure events, including a recall followed by a new call.
/datum/unit_test/ai_api_jobs_base/time_pressure

/datum/unit_test/ai_api_jobs_base/time_pressure/Run()
	. = ..()
	TEST_ASSERT_EQUAL(ai_api_format_round_time(42 MINUTES), "0:42", "Round time is shown as h:mm.")
	TEST_ASSERT_EQUAL(ai_api_format_round_time(AI_API_ROUND_EXPECTED_LENGTH), "2:00", "The expected length is 2:00.")
	TEST_ASSERT(findtext(ai_brain.get_round_clock_section(), "of ~2:00"), "The clock line shows the expected length.")
	var/datum/ai_api_job_list/job_list = ai_brain.get_jobs()
	ai_api_test_make_malf(ai)
	job_list.sync_objective_jobs()
	var/datum/ai_api_job/objective_job = job_list.get_objective_jobs()[1]
	run_job(ai_brain, AI_API_JOB_ACTION_SNOOZE, list("id" = objective_job.id, "seconds" = AI_API_JOB_MAX_SNOOZE_SECONDS))
	TEST_ASSERT(objective_job.is_snoozed(), "The objective job is snoozed while the AI prepares.")
	job_list.announce_time_pressure()
	TEST_ASSERT(!objective_job.is_snoozed(), "Time pressure wakes snoozed objective jobs.")
	TEST_ASSERT_EQUAL(length(events_of(ai_brain, AI_API_EVENT_TIME_SHORT)), 1, "The AI hears once that time is short.")
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	if(!shuttle)
		return
	check_shuttle_edges(shuttle)

/// Calls, recalls and calls the shuttle, and checks the event goes out on each new call only. Restores the shuttle after.
/datum/unit_test/ai_api_jobs_base/time_pressure/proc/check_shuttle_edges(obj/docking_port/mobile/emergency/shuttle)
	var/saved_mode = shuttle.mode
	var/saved_told = GLOB.ai_api_shuttle_called_told
	shuttle.mode = SHUTTLE_IDLE
	GLOB.ai_api_shuttle_called_told = FALSE
	ai_brain.events.Cut()
	shuttle.mode = SHUTTLE_CALL
	ai_api_check_time_pressure()
	ai_api_check_time_pressure()
	TEST_ASSERT_EQUAL(length(events_of(ai_brain, AI_API_EVENT_TIME_SHORT)), 1, "A shuttle call tells once, not on every pass.")
	shuttle.mode = SHUTTLE_RECALL
	ai_api_check_time_pressure()
	shuttle.mode = SHUTTLE_CALL
	ai_api_check_time_pressure()
	TEST_ASSERT_EQUAL(length(events_of(ai_brain, AI_API_EVENT_TIME_SHORT)), 2, "A recall followed by a new call tells again.")
	shuttle.mode = saved_mode
	GLOB.ai_api_shuttle_called_told = saved_told

/// Checks objective jobs: one per incomplete objective, closed by the game, and never by the objective's text.
/datum/unit_test/ai_api_jobs_base/objectives

/datum/unit_test/ai_api_jobs_base/objectives/Run()
	. = ..()
	var/datum/ai_api_job_list/job_list = ai_brain.get_jobs()
	job_list.sync_objective_jobs()
	TEST_ASSERT_EQUAL(length(job_list.jobs), 0, "An AI with no objectives gets no objective jobs.")
	var/datum/antagonist/malf_ai/malf = ai_api_test_make_malf(ai)
	var/datum/objective/done_objective = new /datum/objective
	done_objective.explanation_text = "Already done"
	done_objective.completed = TRUE
	malf.add_objective(done_objective)
	job_list.sync_objective_jobs()
	job_list.sync_objective_jobs()
	TEST_ASSERT_EQUAL(length(job_list.jobs), 1, "Only the incomplete objective gets a job, once.")
	var/datum/ai_api_job/job = job_list.jobs[1]
	TEST_ASSERT(findtext(job.goal, "keep the lights on"), "The job carries the objective's text.")
	var/list/new_events = events_of(ai_brain, AI_API_EVENT_JOB_NEW)
	TEST_ASSERT_EQUAL(length(new_events), 1, "The AI is told about the new job.")
	var/datum/ai_api_event/new_event = new_events[1]
	TEST_ASSERT(findtext(new_event.text, "Plan it"), "The event asks the AI to plan the job.")
	var/datum/ai_api_tool_result/result = run_job(ai_brain, AI_API_JOB_ACTION_COMPLETE, list("id" = job.id, "result" = "It says complete"))
	TEST_ASSERT(result.is_error && findtext(result.text, "game"), "Completing by hand is refused while the game reads the objective as incomplete.")
	var/datum/objective/objective = job.get_objective()
	objective.completed = TRUE
	job.run_pass()
	TEST_ASSERT_EQUAL(job.status, AI_API_JOB_COMPLETED, "The game closes the job when check_completion() reads true.")
	TEST_ASSERT_EQUAL(length(events_of(ai_brain, AI_API_EVENT_JOB_CLOSED)), 1, "The AI is told the game closed it.")
	job_list.sync_objective_jobs()
	TEST_ASSERT_EQUAL(length(job_list.jobs), 0, "A closed objective job is not opened again.")

#undef AI_API_JOBS_TEST_CYBORG
#undef AI_API_JOBS_TEST_PERSON

/// Counter the callback job test flips: TRUE once the condition is met.
GLOBAL_VAR_INIT(ai_api_jobs_test_condition, FALSE)

/// Callback of the job test: a status text until the global is set, then TRUE.
/proc/ai_api_jobs_test_callback()
	return GLOB.ai_api_jobs_test_condition ? TRUE : "Status: not yet"

/// Checks a code-opened job with a callback: pings carry the status, and the job closes itself when the callback returns TRUE.
/datum/unit_test/ai_api_jobs_base/callback_job

/datum/unit_test/ai_api_jobs_base/callback_job/Run()
	. = ..()
	GLOB.ai_api_jobs_test_condition = FALSE
	var/datum/ai_api_job/job = ai_api_open_job_with_check(cyborg_brain, "Clear the gas", "Air is safe", CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_jobs_test_callback)), AI_API_JOB_MIN_CHECK_SECONDS, "Air is clear.")
	TEST_ASSERT_NOTNULL(job, "The job must open.")
	job.check.next_run = 0
	ping(job)
	TEST_ASSERT(job.is_open(), "A callback returning text keeps the job open.")
	var/list/pings = events_of(cyborg_brain, AI_API_EVENT_JOB_PING)
	TEST_ASSERT_EQUAL(length(pings), 1, "The job pings its brain.")
	var/datum/ai_api_event/ping_event = pings[1]
	TEST_ASSERT(findtext(ping_event.text, "Status: not yet"), "The ping carries the callback's status.")
	GLOB.ai_api_jobs_test_condition = TRUE
	job.check.next_run = 0
	job.run_pass()
	TEST_ASSERT_EQUAL(job.status, AI_API_JOB_COMPLETED, "The job closes itself when the callback returns TRUE.")
	var/list/closed = events_of(cyborg_brain, AI_API_EVENT_JOB_CLOSED)
	TEST_ASSERT_EQUAL(length(closed), 1, "The brain hears the game closed it.")
	var/datum/ai_api_event/close_event = closed[1]
	TEST_ASSERT(findtext(close_event.text, "Air is clear."), "The close event carries the given text.")
	GLOB.ai_api_jobs_test_condition = FALSE
