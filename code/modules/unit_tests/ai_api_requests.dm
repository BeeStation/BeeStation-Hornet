/// Name of the speaker the request tests use. No other mob has it.
#define AI_API_REQUESTS_TEST_NAME "Quillon Barrowmere"

/// Base of the request tests that need their own needs board, so the real one is untouched.
/datum/unit_test/ai_api_requests_base
	abstract_type = /datum/unit_test/ai_api_requests_base
	/// The board the real subsystem had before the test.
	var/datum/ai_api_needs_board/saved_board
	/// The board the test uses.
	var/datum/ai_api_needs_board/board

/datum/unit_test/ai_api_requests_base/New()
	. = ..()
	saved_board = SSai_api.needs_board
	board = new
	SSai_api.needs_board = board

/datum/unit_test/ai_api_requests_base/Destroy()
	SSai_api.needs_board = saved_board
	QDEL_NULL(board)
	return ..()

/// Returns a person with a fixed name, standing on the first test turf.
/datum/unit_test/ai_api_requests_base/proc/make_speaker()
	var/mob/living/carbon/human/speaker = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	speaker.real_name = AI_API_REQUESTS_TEST_NAME
	speaker.name = AI_API_REQUESTS_TEST_NAME
	return speaker

/// Returns a cyborg brain playing a cyborg with the given name, on the first test turf.
/datum/unit_test/ai_api_requests_base/proc/make_cyborg_brain(cyborg_name)
	var/mob/living/silicon/robot/robot = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	robot.real_name = cyborg_name
	var/datum/ai_api_brain/cyborg/brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = robot
	return brain

/// Checks which lines are calls for help, which models they fit and what the game can check about them.
/datum/unit_test/ai_api_requests_detection

/datum/unit_test/ai_api_requests_detection/Run()
	for(var/call_text in list("Help!", "MEDIC", "someone fix the hull", "I'm hurt in medbay", "there is a breach", "Fire in the kitchen", "open the door please"))
		TEST_ASSERT(ai_api_is_help_call(call_text), "[call_text] must count as a call for help.")
	for(var/chatter in list("nice weather today", "the engine is humming", "helpful tip: wear gloves"))
		TEST_ASSERT(!ai_api_is_help_call(chatter), "[chatter] must not count as a call for help.")
	TEST_ASSERT_EQUAL(ai_api_request_models("medic, I'm bleeding")[1], "Medical", "Injury words must fit a medical cyborg.")
	TEST_ASSERT_EQUAL(ai_api_request_models("breach in cargo")[1], "Engineering", "A breach must fit an engineering cyborg.")
	TEST_ASSERT_EQUAL(length(ai_api_request_models("help me")), 0, "Any other call must fit every model.")
	TEST_ASSERT_EQUAL(ai_api_request_check_kind("I'm hurt"), AI_API_REQUEST_CHECK_PERSON, "A hurt person is a game check.")
	TEST_ASSERT_EQUAL(ai_api_request_check_kind("no power in here"), AI_API_REQUEST_CHECK_POWER, "A power call is a game check.")
	TEST_ASSERT_EQUAL(ai_api_request_check_kind("open the door"), AI_API_REQUEST_CHECK_NONE, "A door call has no game check.")

/// Checks that a line is a request when it names the silicon or its role, or calls for help, and that silicons never make requests.
/datum/unit_test/ai_api_requests_tagging
	parent_type = /datum/unit_test/ai_api_requests_base

/datum/unit_test/ai_api_requests_tagging/Run()
	var/mob/living/carbon/human/speaker = make_speaker()
	var/datum/ai_api_brain/ai/ai_brain = allocate(/datum/ai_api_brain/ai)
	var/datum/ai_api_brain/cyborg/cyborg_brain = make_cyborg_brain("Gizmo Seven")
	TEST_ASSERT(ai_brain.is_request_line(speaker, "AI, can you open the airlock?"), "Naming the AI must be a request.")
	TEST_ASSERT(!ai_brain.is_request_line(speaker, "the airlock is open"), "Plain talk must not be a request.")
	TEST_ASSERT(ai_brain.is_request_line(speaker, "medic!"), "A call for help must be a request.")
	TEST_ASSERT(cyborg_brain.is_request_line(speaker, "borg, come here"), "Naming the role of a cyborg must be a request for it.")
	TEST_ASSERT(cyborg_brain.is_request_line(speaker, "Gizmo, come here"), "Naming the cyborg must be a request for it.")
	TEST_ASSERT(!cyborg_brain.is_request_line(speaker, "AI, come here"), "Naming only the AI must not be a request for a cyborg.")
	TEST_ASSERT_EQUAL(ai_brain.get_request_attribute(speaker, "AI, hello"), AI_API_REQUEST_ATTRIBUTE, "A request must be tagged.")
	TEST_ASSERT_EQUAL(ai_brain.get_request_attribute(speaker, "lovely day"), "", "Other lines must not be tagged.")
	var/mob/living/silicon/robot/other_robot = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	TEST_ASSERT(!ai_brain.is_request_line(other_robot, "help, AI"), "A silicon is never a requester.")
	TEST_ASSERT_EQUAL(ai_brain.raise_for_request(speaker, "help", AI_API_PRIORITY_LOW), AI_API_PRIORITY_NORMAL, "A request must be at least normal priority.")
	TEST_ASSERT_EQUAL(ai_brain.raise_for_request(speaker, "help", AI_API_PRIORITY_URGENT), AI_API_PRIORITY_URGENT, "A request must never be lowered.")
	TEST_ASSERT_EQUAL(ai_brain.raise_for_request(speaker, "lovely day", AI_API_PRIORITY_LOW), AI_API_PRIORITY_LOW, "Other lines keep their priority.")

/// Checks that a general call for help becomes one need, without a place when the silicon could not know it, and is not repeated.
/datum/unit_test/ai_api_requests_needs
	parent_type = /datum/unit_test/ai_api_requests_base

/datum/unit_test/ai_api_requests_needs/Run()
	var/mob/living/carbon/human/speaker = make_speaker()
	var/datum/ai_api_brain/cyborg/blind_brain = allocate(/datum/ai_api_brain/cyborg) // No body: it cannot see anyone.
	var/datum/ai_api_need/need = blind_brain.raise_request_need(speaker, "medic, I'm hurt")
	TEST_ASSERT_NOTNULL(need, "A call for help must become a need.")
	TEST_ASSERT_EQUAL(need.kind, AI_API_NEED_REQUEST, "The need must be a request.")
	TEST_ASSERT(need.external, "A request is an external need.")
	TEST_ASSERT(need.fits_model("Medical") && !need.fits_model("Janitor"), "A call about injuries must fit medical cyborgs only.")
	TEST_ASSERT(findtext(need.summary, AI_API_REQUESTS_TEST_NAME) && findtext(need.summary, "medic"), "The summary must hold the speaker and a quote: [need.summary]")
	TEST_ASSERT(findtext(need.summary, "location unknown: ask"), "Without a way to know where, the need must say so: [need.summary]")
	TEST_ASSERT_NULL(need.target_ref, "An unplaced need has no target.")
	TEST_ASSERT_NULL(need.place, "An unplaced need has no place.")
	blind_brain.raise_request_need(speaker, "somebody help me please")
	TEST_ASSERT_EQUAL(length(board.needs), 1, "The same speaker within a minute must not add a second need.")
	board.request_log.Cut()
	TEST_ASSERT_NULL(blind_brain.raise_request_need(speaker, "nice weather"), "A line that is no call for help must add nothing.")
	var/datum/ai_api_brain/ai/ai_brain = allocate(/datum/ai_api_brain/ai)
	TEST_ASSERT_NULL(ai_brain.raise_request_need(speaker, "AI, help"), "A request that names the AI is the AI's own: no need.")

/// Checks that the place is filled when the cyborg can see the speaker.
/datum/unit_test/ai_api_requests_place
	parent_type = /datum/unit_test/ai_api_requests_base

/datum/unit_test/ai_api_requests_place/Run()
	var/mob/living/carbon/human/speaker = make_speaker()
	var/datum/ai_api_brain/cyborg/brain = make_cyborg_brain("Gizmo Seven")
	var/datum/ai_api_need/need = brain.raise_request_need(speaker, "help")
	TEST_ASSERT_NOTNULL(need, "A call for help must become a need.")
	TEST_ASSERT_EQUAL(need.get_target(), speaker, "A speaker in sight must be the target.")
	TEST_ASSERT(!findtext(need.summary, "location unknown"), "A placed need must not say the location is unknown: [need.summary]")

/// Checks that a request that names a cyborg is offered to that cyborg first, then claimed and given a job.
/datum/unit_test/ai_api_requests_claim
	parent_type = /datum/unit_test/ai_api_requests_base

/datum/unit_test/ai_api_requests_claim/Run()
	var/mob/living/carbon/human/speaker = make_speaker()
	var/datum/ai_api_brain/cyborg/named = make_cyborg_brain("Gizmo Seven")
	var/datum/ai_api_brain/cyborg/other = make_cyborg_brain("Whirligig Nine")
	var/datum/ai_api_need/need = named.raise_request_need(speaker, "Gizmo, come and fix this")
	TEST_ASSERT_NOTNULL(need, "A request naming a cyborg must become a need.")
	var/turf/here = get_turf(speaker)
	TEST_ASSERT_EQUAL(length(board.get_open_needs(null, here, 3, other)), 0, "Another cyborg must not be offered a need that names someone else.")
	TEST_ASSERT_EQUAL(board.get_open_needs(null, here, 3, named)[1], need, "The named cyborg must be offered the need.")
	need.preferred_until = world.time - 1
	TEST_ASSERT_EQUAL(length(board.get_open_needs(null, here, 3, other)), 1, "After the first call lapses, everyone is offered the need.")
	TEST_ASSERT(board.claim(need, named), "The named cyborg must be able to claim the need.")
	var/datum/ai_api_job/job = named.open_request_job(need)
	TEST_ASSERT_NOTNULL(job, "A claimed request must open a job.")
	TEST_ASSERT(findtext(job.goal, "Quillon"), "The job must say who asked: [job.goal]")
	TEST_ASSERT_NULL(job.check, "A request with no game check pings until it is completed.")
	TEST_ASSERT_NULL(named.open_request_job(need), "A request opens one job only.")

/// Checks that a claimed request about a hurt person is closed by the game when they are treated.
/datum/unit_test/ai_api_requests_game_check
	parent_type = /datum/unit_test/ai_api_requests_base

/datum/unit_test/ai_api_requests_game_check/Run()
	var/mob/living/carbon/human/speaker = make_speaker()
	var/datum/ai_api_brain/cyborg/brain = make_cyborg_brain("Gizmo Seven")
	var/datum/ai_api_need/need = brain.raise_request_need(speaker, "medic, I'm hurt")
	TEST_ASSERT_EQUAL(need.request_check, AI_API_REQUEST_CHECK_PERSON, "An injury call must have a person check.")
	TEST_ASSERT(need.is_request_resolved(), "A healthy person counts as treated.")
	speaker.adjustBruteLoss(speaker.maxHealth * 0.8)
	TEST_ASSERT(!need.is_request_resolved(), "A badly hurt person is not treated.")
	var/datum/ai_api_job/job = brain.open_request_job(need)
	TEST_ASSERT_NOTNULL(job, "The claim must open a job.")
	TEST_ASSERT(istype(job.check, /datum/ai_api_job_check/callback), "The job must be closed by the game's check.")
	speaker.adjustBruteLoss(-speaker.maxHealth)
	speaker.updatehealth()
	TEST_ASSERT(need.is_request_resolved(), "A healed person is treated.")

/// Checks that only a job's own call is fire-and-forget, so another call in the same response cannot change it.
/datum/unit_test/ai_api_requests_job_hold
	parent_type = /datum/unit_test/ai_api_requests_base

/datum/unit_test/ai_api_requests_job_hold/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	var/datum/ai_api_tool/job/job_tool = allocate(/datum/ai_api_tool/job)
	brain.tools_by_name["job"] = job_tool
	TEST_ASSERT(job_tool.is_fire_and_forget(list("action" = AI_API_JOB_ACTION_PROGRESS)), "Noting progress is fire and forget.")
	TEST_ASSERT(!job_tool.is_fire_and_forget(list("action" = AI_API_JOB_ACTION_START)), "Starting a job is not.")
	TEST_ASSERT(!job_tool.fire_and_forget, "The tool's own flag must not carry the state of a call.")
	var/list/progress_block = list("type" = "tool_use", "id" = "a", "name" = "job", "input" = list("action" = AI_API_JOB_ACTION_PROGRESS))
	var/list/start_block = list("type" = "tool_use", "id" = "b", "name" = "job", "input" = list("action" = AI_API_JOB_ACTION_START))
	var/list/results = list(ai_api_priority_test_result(FALSE, "a"), ai_api_priority_test_result(FALSE, "b"))
	TEST_ASSERT(brain.is_no_info_call(progress_block, results), "A job progress that worked must be held.")
	TEST_ASSERT(!brain.is_no_info_call(start_block, results), "A job start must not be held, whatever call came before.")
	TEST_ASSERT(!brain.should_hold_results(list(progress_block, start_block), results), "One call with information sends the whole response.")

#undef AI_API_REQUESTS_TEST_NAME
