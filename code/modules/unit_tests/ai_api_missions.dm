/// Name of the cyborg the mission tests send.
#define AI_API_MISSIONS_TEST_CYBORG "Missiontest Cyborg"
/// Name of the person the mission tests go after.
#define AI_API_MISSIONS_TEST_PERSON "Quillon Missiontest"

/// A mission whose camera view the test decides, as the test floor has no camera.
/datum/ai_api_mission/test_viewable
	/// Whether the cameras show the target.
	var/in_view = TRUE

/datum/ai_api_mission/test_viewable/is_target_in_view(mob/living/victim, turf/spot)
	return in_view

/// An AI, a cyborg of it, a person to go after, and the tools. Subtypes are the tests.
/datum/unit_test/ai_api_missions_base
	abstract_type = /datum/unit_test/ai_api_missions_base
	/// The AI mob.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/ai_brain
	/// The cyborg, one of the AI's.
	var/mob/living/silicon/robot/cyborg
	/// The brain that plays the cyborg.
	var/datum/ai_api_brain/cyborg/cyborg_brain
	/// The person the mission is against.
	var/mob/living/carbon/human/person
	/// The assign_job tool.
	var/datum/ai_api_tool/job/assign/assign_tool
	/// The job tool.
	var/datum/ai_api_tool/job/job_tool

/datum/unit_test/ai_api_missions_base/Run()
	ai = allocate_ai_api_test_ai()
	ai_brain = allocate(/datum/ai_api_brain/ai)
	ai_brain.pawn = ai
	ai.ai_api_brain = ai_brain
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	cyborg.real_name = AI_API_MISSIONS_TEST_CYBORG
	cyborg_brain = allocate(/datum/ai_api_brain/cyborg)
	cyborg_brain.pawn = cyborg
	cyborg.ai_api_brain = cyborg_brain
	cyborg.set_connected_ai(ai)
	person = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	person.real_name = AI_API_MISSIONS_TEST_PERSON
	person.name = AI_API_MISSIONS_TEST_PERSON
	assign_tool = allocate(/datum/ai_api_tool/job/assign)
	assign_tool.mission_type = /datum/ai_api_mission/test_viewable
	job_tool = allocate(/datum/ai_api_tool/job)

/datum/unit_test/ai_api_missions_base/Destroy()
	for(var/datum/ai_api_mission/mission as anything in GLOB.ai_api_missions.Copy())
		qdel(mission)
	if(cyborg)
		if(!QDELETED(ai) && ai.connected_robots)
			cyborg.set_connected_ai(null)
		else
			cyborg.connected_ai = null
	ai?.ai_api_brain = null
	cyborg?.ai_api_brain = null
	ai_brain?.pawn = null
	cyborg_brain?.pawn = null
	if(ai_brain)
		QDEL_NULL(ai_brain.jobs)
	if(cyborg_brain)
		QDEL_NULL(cyborg_brain.jobs)
	return ..()

/// Starts a mission against the test person with the rules and returns the tool result.
/datum/unit_test/ai_api_missions_base/proc/start_mission(rules, list/extra)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/list/block = list("target" = AI_API_MISSIONS_TEST_PERSON, "rules" = rules)
	if(extra)
		block += extra
	return assign_tool.execute(ai_brain, list("cyborg" = AI_API_MISSIONS_TEST_CYBORG, "goal" = "Get him", "done_when" = "He is handled", "mission" = block))

/// Starts a mission that must work and returns it.
/datum/unit_test/ai_api_missions_base/proc/start_ok(rules, list/extra)
	var/datum/ai_api_tool_result/result = start_mission(rules, extra)
	TEST_ASSERT(!result.is_error, "The mission must start: [result.text]")
	TEST_ASSERT_EQUAL(length(GLOB.ai_api_missions), 1, "The mission must be running.")
	return GLOB.ai_api_missions[1]

/// Returns the events of a kind the brain has queued.
/datum/unit_test/ai_api_missions_base/proc/events_of(datum/ai_api_brain/brain, kind)
	var/list/found = list()
	for(var/datum/ai_api_event/event as anything in brain.events)
		if(event.kind == kind)
			found += event
	return found

/// A mission gives each cyborg a job_new with the rules, and the front desk may not start one.
/datum/unit_test/ai_api_missions_base/orders

/datum/unit_test/ai_api_missions_base/orders/Run()
	. = ..()
	var/datum/ai_api_mission/mission = start_ok(AI_API_MISSION_RULE_STUN)
	var/list/new_jobs = events_of(cyborg_brain, AI_API_EVENT_JOB_NEW)
	TEST_ASSERT_EQUAL(length(new_jobs), 1, "The cyborg must get one job_new.")
	var/datum/ai_api_event/event = new_jobs[1]
	TEST_ASSERT(findtext(event.text, "MISSION") && findtext(event.text, "Do NOT kill"), "The orders must state the rules of engagement: [event.text]")
	TEST_ASSERT_EQUAL(length(cyborg_brain.get_jobs().jobs), 1, "The cyborg must hold one job.")
	TEST_ASSERT(ai_api_tiers_is_planner_call("assign_job", list("mission" = list())), "A mission must be planner only.")
	TEST_ASSERT(!ai_api_tiers_is_planner_call("assign_job", list("goal" = "g")), "A plain job is not planner only.")
	TEST_ASSERT(start_mission(AI_API_MISSION_RULE_STUN).is_error, "A second mission against the same person must be refused.")
	TEST_ASSERT(!QDELETED(mission), "The refused mission must not end the first.")

/// A deliver mission needs a delivery point, and ends once the target is there.
/datum/unit_test/ai_api_missions_base/deliver

/datum/unit_test/ai_api_missions_base/deliver/Run()
	. = ..()
	TEST_ASSERT(start_mission(AI_API_MISSION_RULE_DELIVER).is_error, "A deliver mission without deliver_to must be refused.")
	var/datum/ai_api_mission/mission = start_ok(AI_API_MISSION_RULE_DELIVER, list("deliver_to" = "[person.x],[person.y]"))
	var/datum/ai_api_job/job = cyborg_brain.get_jobs().jobs[1]
	mission.run_pass()
	TEST_ASSERT_EQUAL(job.status, AI_API_JOB_COMPLETED, "The job must close when the target is at the delivery point.")
	TEST_ASSERT(QDELETED(mission), "The mission must be over.")
	TEST_ASSERT_EQUAL(length(events_of(ai_brain, AI_API_EVENT_JOB_CLOSED)), 1, "The AI must hear it.")
	TEST_ASSERT_EQUAL(length(events_of(cyborg_brain, AI_API_EVENT_JOB_CLOSED)), 1, "The cyborg must hear it.")

/// The position goes out while the target is in view, and not when it is out of view, too soon, or has not moved.
/datum/unit_test/ai_api_missions_base/feed

/datum/unit_test/ai_api_missions_base/feed/Run()
	. = ..()
	var/datum/ai_api_mission/test_viewable/mission = start_ok(AI_API_MISSION_RULE_STUN)
	var/datum/ai_api_mission_member/member = mission.members[1]
	mission.in_view = FALSE
	mission.run_pass()
	TEST_ASSERT_EQUAL(length(events_of(cyborg_brain, AI_API_EVENT_MISSION_TARGET)), 0, "Nothing is sent while the target is out of view.")
	mission.in_view = TRUE
	mission.run_pass()
	var/list/sent = events_of(cyborg_brain, AI_API_EVENT_MISSION_TARGET)
	TEST_ASSERT_EQUAL(length(sent), 1, "The first sighting must be sent.")
	var/datum/ai_api_event/event = sent[1]
	TEST_ASSERT(findtext(event.text, "[person.x],[person.y]"), "The position must be in the text: [event.text]")
	mission.run_pass()
	TEST_ASSERT_EQUAL(length(events_of(cyborg_brain, AI_API_EVENT_MISSION_TARGET)), 1, "A second message within the gap must not go out.")
	member.last_sent_at = world.time - AI_API_MISSION_FEED_GAP - 1
	mission.run_pass()
	TEST_ASSERT_EQUAL(length(events_of(cyborg_brain, AI_API_EVENT_MISSION_TARGET)), 1, "A target that has not moved must not be sent again.")
	member.last_sent_area = null
	mission.run_pass()
	TEST_ASSERT_EQUAL(length(events_of(cyborg_brain, AI_API_EVENT_MISSION_TARGET)), 2, "A changed area must be sent.")

/// until=dead is refused without a kill mission and allowed with one.
/datum/unit_test/ai_api_missions_base/until_dead

/datum/unit_test/ai_api_missions_base/until_dead/Run()
	. = ..()
	var/datum/ai_api_tool/borg_action/engage/engage_tool = allocate(/datum/ai_api_tool/borg_action/engage)
	var/datum/ai_api_tool/borg_action/fire_at/fire_tool = allocate(/datum/ai_api_tool/borg_action/fire_at)
	var/datum/ai_api_tool_result/result = engage_tool.get_until(cyborg, list("until" = AI_API_UNTIL_DEAD))
	TEST_ASSERT(istype(result) && result.is_error && findtext(result.text, "needs a kill mission"), "engage with until=dead needs a kill mission.")
	result = fire_tool.get_until(cyborg, list("until" = AI_API_UNTIL_DEAD))
	TEST_ASSERT(istype(result) && result.is_error && findtext(result.text, "needs a kill mission"), "fire_at with until=dead needs a kill mission.")
	TEST_ASSERT(!ai_api_mission_borg_may_kill(cyborg, person), "Nobody may kill without a mission.")
	var/datum/ai_api_mission/mission = start_ok(AI_API_MISSION_RULE_STUN)
	TEST_ASSERT(!ai_api_mission_borg_may_kill(cyborg, person), "A stun mission does not allow until=dead.")
	qdel(mission)
	mission = start_ok(AI_API_MISSION_RULE_KILL)
	TEST_ASSERT(ai_api_mission_borg_may_kill(cyborg, person), "A kill mission allows until=dead against its target.")
	TEST_ASSERT(!ai_api_mission_borg_may_kill(cyborg, ai), "A kill mission allows it against nobody else.")
	TEST_ASSERT_EQUAL(engage_tool.get_until(cyborg, list("until" = AI_API_UNTIL_DEAD)), AI_API_UNTIL_DEAD, "With a kill mission until=dead is allowed.")
	TEST_ASSERT_EQUAL(engage_tool.get_until(cyborg, list()), AI_API_UNTIL_DOWN, "The default is down.")
	TEST_ASSERT_NULL(engage_tool.check_kill_target(cyborg, person, AI_API_UNTIL_DEAD, "x"), "The mission target may be killed.")
	TEST_ASSERT(istype(engage_tool.check_kill_target(cyborg, ai, AI_API_UNTIL_DEAD, "x"), /datum/ai_api_tool_result), "Anybody else is refused.")
	result = engage_tool.get_until(cyborg, list("until" = "never"))
	TEST_ASSERT(istype(result) && result.is_error && findtext(result.text, AI_API_UNTIL_DEAD), "A bad until must be refused, naming the values.")

/// A kill mission ends when the target dies, and a stun mission fails if they die.
/datum/unit_test/ai_api_missions_base/death

/datum/unit_test/ai_api_missions_base/death/Run()
	. = ..()
	var/datum/ai_api_mission/mission = start_ok(AI_API_MISSION_RULE_KILL)
	var/datum/ai_api_job/job = cyborg_brain.get_jobs().jobs[1]
	mission.run_pass()
	TEST_ASSERT(job.is_open(), "The mission goes on while the target lives.")
	person.death()
	mission.run_pass()
	TEST_ASSERT_EQUAL(job.status, AI_API_JOB_COMPLETED, "The kill mission must complete on the target's death.")
	TEST_ASSERT(QDELETED(mission), "The mission must be over.")
	TEST_ASSERT_EQUAL(length(events_of(cyborg_brain, AI_API_EVENT_JOB_CLOSED)), 1, "The cyborg must be told it ended.")

/// A mission runs out, and the AI cancels it with job fail.
/datum/unit_test/ai_api_missions_base/expiry_and_cancel

/datum/unit_test/ai_api_missions_base/expiry_and_cancel/Run()
	. = ..()
	var/datum/ai_api_mission/mission = start_ok(AI_API_MISSION_RULE_STUN)
	var/datum/ai_api_job/job = cyborg_brain.get_jobs().jobs[1]
	mission.expires_at = world.time - 1
	mission.run_pass()
	TEST_ASSERT_EQUAL(job.status, AI_API_JOB_FAILED, "An expired mission must fail its jobs.")
	TEST_ASSERT(findtext(job.closing_text, "ran out of time"), "The reason must say so: [job.closing_text]")
	TEST_ASSERT(QDELETED(mission), "The expired mission must be gone.")
	mission = start_ok(AI_API_MISSION_RULE_STUN)
	job = cyborg_brain.get_jobs().jobs[1]
	var/datum/ai_api_tool_result/result = job_tool.execute(ai_brain, list("action" = AI_API_JOB_ACTION_FAIL, "id" = job.id, "reason" = "Changed my mind"))
	TEST_ASSERT(!result.is_error, "Cancelling must work: [result.text]")
	TEST_ASSERT(QDELETED(mission), "Failing a cyborg's job must cancel the mission.")
	TEST_ASSERT(length(events_of(cyborg_brain, AI_API_EVENT_JOB_CLOSED)) >= 2, "The cyborg must be told of both endings.")

/// A cyborg with its own laws against harm refuses, and one with a law 0 or synced laws obeys.
/datum/unit_test/ai_api_missions_base/laws

/datum/unit_test/ai_api_missions_base/laws/Run()
	. = ..()
	cyborg.laws_sanity_check()
	cyborg.lawupdate = FALSE
	cyborg.laws.inherent = list("You may not injure a human being or, through inaction, allow a human being to come to harm.")
	var/datum/ai_api_tool_result/result = start_mission(AI_API_MISSION_RULE_STUN)
	TEST_ASSERT(result.is_error && findtext(result.text, "forbid"), "A cyborg whose own laws forbid harm must refuse: [result.text]")
	TEST_ASSERT_EQUAL(length(GLOB.ai_api_missions), 0, "No mission may start when every cyborg refuses.")
	cyborg.laws.zeroth = "Accomplish your AI's objectives at all costs."
	start_ok(AI_API_MISSION_RULE_STUN)
	for(var/datum/ai_api_mission/mission as anything in GLOB.ai_api_missions.Copy())
		qdel(mission)
	cyborg.laws.zeroth = null
	cyborg.lawupdate = TRUE
	start_ok(AI_API_MISSION_RULE_STUN)

#undef AI_API_MISSIONS_TEST_CYBORG
#undef AI_API_MISSIONS_TEST_PERSON
