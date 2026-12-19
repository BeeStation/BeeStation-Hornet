/// Checks that the digest diff reports only what changed: new injuries, supermatter moves, new alarms and newly idle cyborgs.
/datum/unit_test/ai_api_rounds_diff

/datum/unit_test/ai_api_rounds_diff/Run()
	var/list/first = list(
		AI_API_ROUNDS_PART_CREW = list("Pat" = "critical in Cargo"),
		AI_API_ROUNDS_PART_SM = list("Engine" = list(100, 400)),
		AI_API_ROUNDS_PART_ALARMS = list("Power alarm in Cargo" = TRUE),
		AI_API_ROUNDS_PART_IDLE = list("Unit 1" = TRUE),
	)
	var/list/lines = ai_api_rounds_diff(null, first)
	TEST_ASSERT_EQUAL(length(lines), 3, "The first digest must report crew, alarms and idle cyborgs but not a healthy supermatter: [lines.Join(" ")]")
	TEST_ASSERT_EQUAL(length(ai_api_rounds_diff(first, first.Copy())), 0, "An unchanged station must give no digest lines.")
	var/list/second = list(
		AI_API_ROUNDS_PART_CREW = list("Pat" = "injured in Medbay", "Sam" = "injured in Bar"),
		AI_API_ROUNDS_PART_SM = list("Engine" = list(95, 600)),
		AI_API_ROUNDS_PART_ALARMS = list("Power alarm in Cargo" = TRUE, "Atmosphere alarm in Bar" = TRUE),
		AI_API_ROUNDS_PART_IDLE = list("Unit 1" = TRUE),
	)
	var/text = ai_api_rounds_diff(first, second).Join(" ")
	TEST_ASSERT(findtext(text, "Pat injured in Medbay") && findtext(text, "Sam injured in Bar"), "Changed and new crew must be listed: [text]")
	TEST_ASSERT(findtext(text, "falling") && findtext(text, "rising"), "The supermatter line must give both trends: [text]")
	TEST_ASSERT(findtext(text, "Atmosphere alarm in Bar") && !findtext(text, "Power alarm in Cargo"), "Only the new alarm must be listed: [text]")
	TEST_ASSERT(!findtext(text, "idle"), "A cyborg that was already idle must not be listed again: [text]")
	var/recovered = ai_api_rounds_diff(second, list(AI_API_ROUNDS_PART_CREW = list("Sam" = "injured in Bar"))).Join(" ")
	TEST_ASSERT(findtext(recovered, "No longer hurt") && findtext(recovered, "Pat"), "Someone who recovered must be named: [recovered]")

/// Checks that crew sensor rows turn into injured and critical entries, and the dead, the healthy and the unknown are left out.
/datum/unit_test/ai_api_rounds_crew

/datum/unit_test/ai_api_rounds_crew/Run()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	var/list/sensors = list(
		list("name" = "Pat", "life_status" = UNCONSCIOUS, "brutedam" = 0, "burndam" = 0, "toxdam" = 0, "oxydam" = 0, "area" = "Cargo"),
		list("name" = "Sam", "life_status" = CONSCIOUS, "brutedam" = 15, "burndam" = 10, "toxdam" = 0, "oxydam" = 0, "area" = "Bar"),
		list("name" = "Well", "life_status" = CONSCIOUS, "brutedam" = 2, "burndam" = 0, "toxdam" = 0, "oxydam" = 0),
		list("name" = "Dead", "life_status" = DEAD),
		list("name" = "Blind", "life_status" = CONSCIOUS),
		list("name" = "Gone", "missing" = TRUE),
	)
	var/list/found = brain.collect_rounds_crew(sensors)
	TEST_ASSERT_EQUAL(length(found), 2, "Only the critical and the injured must be listed, got [length(found)].")
	TEST_ASSERT_EQUAL(found["Pat"], "critical in Cargo", "A person who is not conscious must be critical.")
	TEST_ASSERT_EQUAL(found["Sam"], "injured in Bar", "Enough total damage must count as injured.")

/// Checks that the board keeps one need per thing, hands a need to one claimer, and frees it when the claimer is gone.
/datum/unit_test/ai_api_needs_claims

/datum/unit_test/ai_api_needs_claims/Run()
	var/datum/ai_api_needs_board/board = new
	var/obj/item/target = allocate(/obj/item, run_loc_floor_bottom_left)
	var/datum/ai_api_need/need = board.add_need(AI_API_NEED_JANITOR, "A mess", target, AI_API_NEED_MODELS_JANITOR)
	TEST_ASSERT_NOTNULL(need, "A need with a summary must be added.")
	TEST_ASSERT_EQUAL(board.add_need(AI_API_NEED_JANITOR, "A mess, said again", target, AI_API_NEED_MODELS_JANITOR), need, "The same target and kind must keep one need.")
	TEST_ASSERT_EQUAL(length(board.needs), 1, "The board must hold one need.")
	TEST_ASSERT_NULL(board.add_need(AI_API_NEED_JANITOR, "", target, list()), "A need with no text must be refused.")
	TEST_ASSERT_EQUAL(board.get_need(need.id), need, "A need must be found by its id.")
	TEST_ASSERT_NULL(board.get_need("N9999"), "An unknown id must find nothing.")
	var/datum/ai_api_brain/cyborg/first = allocate(/datum/ai_api_brain/cyborg)
	var/datum/ai_api_brain/cyborg/second = allocate(/datum/ai_api_brain/cyborg)
	TEST_ASSERT(board.claim(need, first), "An open need must be claimable.")
	TEST_ASSERT(!board.claim(need, second), "A held need must not be claimable by another brain.")
	TEST_ASSERT(board.claim(need, first), "The holder may claim it again.")
	TEST_ASSERT_EQUAL(board.get_claimed_by(first), need, "The holder must find its need.")
	board.release(need)
	TEST_ASSERT(board.claim(need, second), "A released need must be claimable.")
	board.expire_claims() // The brain never attached, so it cannot act: its claim is stale.
	TEST_ASSERT(need.is_unclaimed(), "A claim by a brain that cannot act must expire.")
	QDEL_NULL(board)

/// Checks that open needs are filtered by model and claim and sorted by distance, and that a rebuild keeps claims of needs it sees again.
/datum/unit_test/ai_api_needs_open

/datum/unit_test/ai_api_needs_open/Run()
	var/datum/ai_api_needs_board/board = new
	var/obj/item/near = allocate(/obj/item, run_loc_floor_bottom_left)
	var/obj/item/far = allocate(/obj/item, locate(run_loc_floor_bottom_left.x + 5, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	var/datum/ai_api_need/far_need = board.add_need(AI_API_NEED_ENGINEERING, "Far", far, AI_API_NEED_MODELS_ENGINEERING)
	var/datum/ai_api_need/near_need = board.add_need(AI_API_NEED_ENGINEERING, "Near", near, AI_API_NEED_MODELS_ENGINEERING)
	var/datum/ai_api_need/any_need = board.add_need(AI_API_NEED_REQUEST, "Anyone", far, list())
	var/list/engineer = board.get_open_needs("Engineering", run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(engineer[1], near_need, "The nearest need must come first.")
	TEST_ASSERT_EQUAL(length(engineer), 3, "An engineering cyborg fits all three needs.")
	var/list/janitor = board.get_open_needs("Janitor", run_loc_floor_bottom_left)
	TEST_ASSERT(length(janitor) == 1 && janitor[1] == any_need, "A janitor must only get the needs for every model.")
	var/datum/ai_api_brain/cyborg/borg_brain = allocate(/datum/ai_api_brain/cyborg)
	board.claim(near_need, borg_brain)
	TEST_ASSERT(!(near_need in board.get_open_needs("Engineering", run_loc_floor_bottom_left)), "A claimed need must not be offered.")
	TEST_ASSERT_EQUAL(length(board.get_open_needs("Engineering", run_loc_floor_bottom_left, 1)), 1, "The limit must cap the list.")
	board.rebuild_number++
	board.add_need(AI_API_NEED_ENGINEERING, "Far again", far, AI_API_NEED_MODELS_ENGINEERING)
	TEST_ASSERT_EQUAL(far_need.summary, "Far again", "Adding the same need again must refresh its text.")
	QDEL_NULL(board)

/// Checks that an idle cyborg with a model is offered the nearest need once, and one with no model or not idle long enough is not.
/datum/unit_test/ai_api_needs_idle_offer

/datum/unit_test/ai_api_needs_idle_offer/Run()
	var/datum/ai_api_needs_board/old_board = SSai_api.needs_board
	var/datum/ai_api_needs_board/board = new
	board.last_rebuild = world.time // Keeps the offer from scanning the test station.
	SSai_api.needs_board = board
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/obj/item/target = allocate(/obj/item, run_loc_floor_bottom_left)
	var/datum/ai_api_need/need = board.add_need(AI_API_NEED_REQUEST, "Fetch the thing", target, list())
	var/datum/ai_api_brain/cyborg/brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = borg
	brain.idle_since = world.time - AI_API_NEEDS_OFFER_DELAY - 1
	brain.maybe_offer_need()
	TEST_ASSERT_EQUAL(length(brain.events), 0, "A cyborg with no model must not be offered a need.")
	TEST_ASSERT_EQUAL(brain.get_needs_section(), "", "A cyborg with no model must see no needs.")
	borg.model.transform_to(/obj/item/robot_model/janitor)
	sleep(5 SECONDS) // The model change takes a moment.
	brain.idle_since = world.time
	brain.maybe_offer_need()
	TEST_ASSERT_EQUAL(length(brain.events), 0, "A cyborg that just went idle must not be offered a need yet.")
	brain.idle_since = world.time - AI_API_NEEDS_OFFER_DELAY - 1
	brain.maybe_offer_need()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "An idle cyborg with a model must be offered a need.")
	var/datum/ai_api_event/offer = brain.events[1]
	TEST_ASSERT(findtext(offer.text, need.id) && findtext(offer.text, "cyborg_take_need"), "The offer must name the need and the tool: [offer.text]")
	brain.maybe_offer_need()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A second offer must wait for the repeat time.")
	TEST_ASSERT(findtext(brain.get_needs_section(), need.id), "The context must list the open need.")
	board.claim(need, brain)
	TEST_ASSERT(findtext(brain.get_needs_section(), "You hold"), "The context must say which need the cyborg holds.")
	brain.pawn = null // The brain never attached, so it must not detach.
	SSai_api.needs_board = old_board
	QDEL_NULL(board)
