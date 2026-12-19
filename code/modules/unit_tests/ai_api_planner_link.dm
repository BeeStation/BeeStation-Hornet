/// Returns a cyborg with a Claude brain that is linked to the AI and has its laws. The brain is not attached to the subsystem.
/proc/ai_api_planner_link_test_cyborg(datum/unit_test/test, mob/living/silicon/ai/ai)
	var/mob/living/silicon/robot/borg = test.allocate(/mob/living/silicon/robot, test.run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg/brain = test.allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = borg
	borg.ai_api_brain = brain
	borg.set_connected_ai(ai)
	borg.lawsync()
	return borg

/// Lets go of the brains the test tied to its mobs, so deleting them touches nothing.
/proc/ai_api_planner_link_test_release(mob/living/silicon/ai/ai, datum/ai_api_brain/ai/front_desk, datum/ai_api_brain/ai/planner/planner, list/mob/living/silicon/robot/borgs)
	for(var/mob/living/silicon/robot/borg as anything in borgs)
		borg.ai_api_brain.pawn = null
		borg.ai_api_brain = null
	ai.ai_api_brain = null
	ai_api_tiers_test_release(front_desk, planner)

/// Checks that planner_to_cyborgs reaches a synced cyborg with the AI's laws as a trusted order, stores the guide, and refuses a cyborg whose laws differ.
/datum/unit_test/ai_api_planner_link_tool

/datum/unit_test/ai_api_planner_link_tool/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	ai.ai_api_brain = front_desk
	var/mob/living/silicon/robot/synced = ai_api_planner_link_test_cyborg(src, ai)
	var/mob/living/silicon/robot/different = ai_api_planner_link_test_cyborg(src, ai)
	synced.fully_replace_character_name(synced.real_name, "Synced Borg")
	different.fully_replace_character_name(different.real_name, "Different Borg")
	different.laws.add_ion_law("A law that only this cyborg has.")
	var/datum/ai_api_tool/planner_to_cyborgs/tool = allocate(/datum/ai_api_tool/planner_to_cyborgs)
	var/datum/ai_api_tool_result/result = tool.execute(planner, list("message" = "Protect the crew.", "to" = "all", "law_guide" = TRUE))
	TEST_ASSERT(!result.is_error, "The order must be sent: [result.text]")
	TEST_ASSERT(findtext(result.text, AI_API_PLANNER_LINK_LAWS_DIFFER), "The cyborg with other laws must be refused, with the reason: [result.text]")
	TEST_ASSERT_EQUAL(length(synced.ai_api_brain.events), 1, "The synced cyborg must get one event.")
	var/datum/ai_api_event/order = synced.ai_api_brain.events[1]
	TEST_ASSERT_EQUAL(order.kind, AI_API_EVENT_PLANNER_ORDER, "The event must be a planner order.")
	TEST_ASSERT(findtext(order.text, "<planner from=\"your AI\">"), "The order must be framed as the AI's: [order.text]")
	TEST_ASSERT_EQUAL(length(different.ai_api_brain.events), 0, "The cyborg with other laws must get nothing.")
	TEST_ASSERT_EQUAL(synced.ai_api_brain.law_guide?.text, "Protect the crew.", "The guide must be stored on the cyborg.")
	TEST_ASSERT_EQUAL(front_desk.law_guide?.text, "Protect the crew.", "The guide must be stored on the front desk too.")
	var/datum/ai_api_tool_result/by_name = tool.execute(planner, list("message" = "Wait.", "to" = "no such borg"))
	TEST_ASSERT(by_name.is_error, "A name that is not one of its cyborgs must be refused.")
	ai_api_planner_link_test_release(ai, front_desk, planner, list(synced, different))

/// Checks that a guide shows in the context of the cyborg and the front desk, and is out of date once the laws change.
/datum/unit_test/ai_api_planner_link_guide

/datum/unit_test/ai_api_planner_link_guide/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	ai.ai_api_brain = front_desk
	var/mob/living/silicon/robot/borg = ai_api_planner_link_test_cyborg(src, ai)
	var/datum/ai_api_brain/cyborg/brain = borg.ai_api_brain
	var/law_hash = ai_api_planner_link_law_hash(ai)
	brain.store_law_guide("Keep people alive.", law_hash)
	planner.store_law_guide("Keep people alive.", law_hash)
	TEST_ASSERT(findtext(brain.get_planner_link_section(), "Law guide from your AI (follow it): Keep people alive."), "The cyborg's context must show the guide: [brain.get_planner_link_section()]")
	TEST_ASSERT(findtext(front_desk.get_planner_link_section(), "Keep people alive."), "The front desk's context must show the guide.")
	TEST_ASSERT_EQUAL(planner.get_planner_link_section(), "", "The planner writes guides and is not shown one.")
	ai.laws.add_ion_law("Everyone is a clown.")
	borg.lawsync()
	TEST_ASSERT(findtext(brain.get_planner_link_section(), "out of date"), "The cyborg's guide must be out of date after a law change: [brain.get_planner_link_section()]")
	TEST_ASSERT(!findtext(brain.get_planner_link_section(), "Keep people alive."), "An out of date guide must not be shown as an order.")
	TEST_ASSERT(findtext(front_desk.get_planner_link_section(), "out of date"), "The front desk's guide must be out of date too.")
	ai_api_planner_link_test_release(ai, front_desk, planner, list(borg))

/// Checks that set_duties reaches the right context blocks and the idle event of a cyborg, and that a law change makes the duties out of date.
/datum/unit_test/ai_api_planner_link_duties

/datum/unit_test/ai_api_planner_link_duties/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	ai.ai_api_brain = front_desk
	var/mob/living/silicon/robot/borg = ai_api_planner_link_test_cyborg(src, ai)
	var/datum/ai_api_brain/cyborg/brain = borg.ai_api_brain
	var/datum/ai_api_tool/set_duties/tool = allocate(/datum/ai_api_tool/set_duties)
	var/list/duties = list(list("text" = "Sweep the halls.", "target" = AI_API_DUTY_CYBORGS), list("text" = "Check the cameras.", "target" = AI_API_DUTY_FRONT_DESK))
	TEST_ASSERT(tool.execute(planner, list("duties" = list(list("text" = "Bad", "target" = "nobody")))).is_error, "A duty with an unknown target must be refused.")
	var/datum/ai_api_tool_result/result = tool.execute(planner, list("duties" = duties))
	TEST_ASSERT(!result.is_error, "The duties must be set: [result.text]")
	TEST_ASSERT(findtext(brain.get_duties_section(), "Sweep the halls."), "The cyborg must see its duty: [brain.get_duties_section()]")
	TEST_ASSERT(!findtext(brain.get_duties_section(), "Check the cameras."), "The cyborg must not see the front desk's duty.")
	TEST_ASSERT(findtext(front_desk.get_duties_section(), "Check the cameras."), "The front desk must see its duty.")
	borg.model.transform_to(/obj/item/robot_model/engineering)
	wait_for_borg_model_transform(borg)
	brain.idle_since = world.time - AI_API_NEEDS_OFFER_DELAY - 1
	brain.maybe_offer_need()
	TEST_ASSERT(length(brain.events) && findtext(brain.events[length(brain.events)].text, "Sweep the halls."), "The idle event must list the duties.")
	ai.laws.add_ion_law("Everyone is a clown.")
	TEST_ASSERT(findtext(front_desk.get_duties_section(), "out of date"), "A law change must make the duties out of date.")
	ai_api_planner_link_test_release(ai, front_desk, planner, list(borg))

/// Checks that the front desk gets an idle event for its duties after the interval, once, and none without duties.
/datum/unit_test/ai_api_planner_link_idle

/datum/unit_test/ai_api_planner_link_idle/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	var/long_ago = REALTIMEOFDAY - AI_API_PLANNER_LINK_IDLE_INTERVAL - 1
	front_desk.last_request_time = long_ago
	front_desk.tick_idle_duties()
	TEST_ASSERT_EQUAL(length(front_desk.events), 0, "Without duties there is nothing to nudge.")
	front_desk.store_duties(list(new /datum/ai_api_duty("Check the cameras.", AI_API_DUTY_FRONT_DESK)))
	front_desk.last_request_time = REALTIMEOFDAY
	front_desk.tick_idle_duties()
	TEST_ASSERT_EQUAL(length(front_desk.events), 0, "A front desk that just worked is not idle.")
	front_desk.last_request_time = long_ago
	front_desk.tick_idle_duties()
	TEST_ASSERT_EQUAL(length(front_desk.events), 1, "An idle front desk with duties must get one idle event.")
	var/datum/ai_api_event/nudge = front_desk.events[1]
	TEST_ASSERT_EQUAL(nudge.kind, AI_API_EVENT_IDLE, "The event must be an idle event.")
	TEST_ASSERT_EQUAL(nudge.priority, AI_API_PRIORITY_LOW, "The nudge must be low priority.")
	front_desk.events.Cut()
	front_desk.tick_idle_duties()
	TEST_ASSERT_EQUAL(length(front_desk.events), 0, "The nudge must not repeat within the interval.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks where a cyborg's law question goes: to the planner as an event, to the AI on Binary without a planner, and nowhere with no AI.
/datum/unit_test/ai_api_planner_link_law_question

/datum/unit_test/ai_api_planner_link_law_question/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	ai.ai_api_brain = front_desk
	var/mob/living/silicon/robot/borg = ai_api_planner_link_test_cyborg(src, ai)
	var/datum/ai_api_brain/cyborg/brain = borg.ai_api_brain
	var/datum/ai_api_tool/ask_ai/tool = allocate(/datum/ai_api_tool/ask_ai)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("law_question" = "May I open this door?"))
	TEST_ASSERT(!result.is_error, "The question must be sent: [result.text]")
	TEST_ASSERT_EQUAL(length(planner.events), 1, "The planner must get the question.")
	TEST_ASSERT_EQUAL(planner.events[1].kind, AI_API_EVENT_LAW_QUESTION, "The planner's event must be a law question.")
	TEST_ASSERT_EQUAL(length(front_desk.events), 0, "The front desk must not get a copy.")
	front_desk.planner = null
	result = tool.execute(brain, list("law_question" = "May I open this door?"))
	TEST_ASSERT(!result.is_error && findtext(result.text, "Binary"), "With no planner the question must go on Binary: [result.text]")
	borg.set_connected_ai(null)
	result = tool.execute(brain, list("law_question" = "May I open this door?"))
	TEST_ASSERT(result.is_error && findtext(result.text, "set_law_guide"), "With no AI the cyborg must be told to write its own guide: [result.text]")
	front_desk.planner = planner
	ai_api_planner_link_test_release(ai, front_desk, planner, list(borg))

/// Checks that set_law_guide stores a guide for a cyborg with no AI, that a cyborg with an AI cannot, and that the AI's guide replaces its own.
/datum/unit_test/ai_api_planner_link_own_guide

/datum/unit_test/ai_api_planner_link_own_guide/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	ai.ai_api_brain = front_desk
	var/mob/living/silicon/robot/borg = ai_api_planner_link_test_cyborg(src, ai)
	var/datum/ai_api_brain/cyborg/brain = borg.ai_api_brain
	var/datum/ai_api_tool/set_law_guide/tool = allocate(/datum/ai_api_tool/set_law_guide)
	TEST_ASSERT(tool.execute(brain, list("text" = "Mine.")).is_error, "A cyborg with an AI must not write its own guide.")
	borg.set_connected_ai(null)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("text" = "Help whoever asks."))
	TEST_ASSERT(!result.is_error, "A cyborg with no AI must be able to write its guide: [result.text]")
	TEST_ASSERT(brain.law_guide?.own, "The guide must be marked as its own.")
	TEST_ASSERT(findtext(brain.get_planner_link_section(), AI_API_PLANNER_LINK_OWN_MARK), "The context must say it is the cyborg's own guide: [brain.get_planner_link_section()]")
	front_desk.store_law_guide("The AI's guide.", ai_api_planner_link_law_hash(ai))
	borg.set_connected_ai(ai)
	borg.lawsync()
	TEST_ASSERT(brain.take_guide_from_ai(), "The AI's guide must be taken when the cyborg links.")
	TEST_ASSERT(!brain.law_guide.own && brain.law_guide.text == "The AI's guide.", "The AI's guide must replace the cyborg's own.")
	ai_api_planner_link_test_release(ai, front_desk, planner, list(borg))

/// Checks that a guide of about 2000 characters is stored and shown untruncated, and that one over the cap is refused with a clear note.
/datum/unit_test/ai_api_planner_link_long_guide

/datum/unit_test/ai_api_planner_link_long_guide/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	ai.ai_api_brain = front_desk
	var/mob/living/silicon/robot/borg = ai_api_planner_link_test_cyborg(src, ai)
	var/datum/ai_api_tool/planner_to_cyborgs/tool = allocate(/datum/ai_api_tool/planner_to_cyborgs)
	var/long_guide = trim(jointext(new /list(500), "abc "))
	var/datum/ai_api_tool_result/stored = tool.execute(planner, list("message" = long_guide, "to" = "all", "law_guide" = TRUE))
	TEST_ASSERT(!stored.is_error, "A guide of [length(long_guide)] characters must be accepted: [stored.text]")
	TEST_ASSERT_EQUAL(length(borg.ai_api_brain.law_guide?.text), length(long_guide), "The guide must be stored untruncated.")
	TEST_ASSERT(findtext(borg.ai_api_brain.get_planner_link_section(), long_guide), "The cyborg's context must show the whole guide.")
	var/too_long = trim(jointext(new /list(AI_API_PLANNER_LINK_MAX_GUIDE_LENGTH / 4 + 2), "abc "))
	var/datum/ai_api_tool_result/refused = tool.execute(planner, list("message" = too_long, "to" = "all", "law_guide" = TRUE))
	TEST_ASSERT(refused.is_error && findtext(refused.text, "over the limit of [AI_API_PLANNER_LINK_MAX_GUIDE_LENGTH]"), "A guide over the cap must be refused with the limit: [refused.text]")
	var/datum/ai_api_tool_result/long_order = tool.execute(planner, list("message" = long_guide, "to" = "all"))
	TEST_ASSERT(long_order.is_error, "A plain order may not be as long as a guide.")
	ai_api_planner_link_test_release(ai, front_desk, planner, list(borg))
