/// Checks that check_agents names a linked cyborg and shows the front desk's standing note with its id, and can show one agent only.
/datum/unit_test/ai_api_agent_check_tool

/datum/unit_test/ai_api_agent_check_tool/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	ai.ai_api_brain = front_desk
	var/mob/living/silicon/robot/borg = ai_api_planner_link_test_cyborg(src, ai)
	borg.fully_replace_character_name(borg.real_name, "Check Borg")
	front_desk.add_standing_instruction("Help kindly, never harm.")
	var/datum/ai_api_tool/check_agents/tool = planner.tools_by_name["check_agents"]
	TEST_ASSERT_NOTNULL(tool, "The planner must have check_agents.")
	TEST_ASSERT_NULL(front_desk.tools_by_name["check_agents"], "The front desk must not have check_agents.")
	var/datum/ai_api_tool_result/all = tool.execute(planner, list())
	TEST_ASSERT(!all.is_error, "check_agents must work: [all.text]")
	TEST_ASSERT(findtext(all.text, "Check Borg"), "It must name the linked cyborg: [all.text]")
	TEST_ASSERT(findtext(all.text, "S1 Help kindly"), "It must show the standing note with its id: [all.text]")
	var/datum/ai_api_tool_result/one = tool.execute(planner, list("name" = "check b"))
	TEST_ASSERT(!one.is_error && !findtext(one.text, "Standing notes"), "A name must show only that agent: [one.text]")
	TEST_ASSERT(tool.execute(planner, list("name" = "nobody")).is_error, "An unknown name is an error.")
	ai_api_planner_link_test_release(ai, front_desk, planner, list(borg))

/// Checks that a law change clears the standing notes and tells the planner so.
/datum/unit_test/ai_api_agent_check_law_change

/datum/unit_test/ai_api_agent_check_law_change/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	front_desk.add_standing_instruction("Help kindly, never harm.")
	front_desk.report_law_change()
	TEST_ASSERT_EQUAL(length(front_desk.standing_instructions), 0, "A law change must clear the standing notes.")
	var/datum/ai_api_event/event = planner.events[length(planner.events)]
	TEST_ASSERT(findtext(event.text, AI_API_TIERS_STANDING_CLEARED_TEXT), "The planner's law change event must say the notes were cleared: [event.text]")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks that the check-in note goes to the planner only, and only once per interval.
/datum/unit_test/ai_api_agent_check_throttle

/datum/unit_test/ai_api_agent_check_throttle/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	TEST_ASSERT(!front_desk.queue_agent_check(), "With nothing to check there is no note.")
	front_desk.add_standing_instruction("Keep the engine cool.")
	TEST_ASSERT(front_desk.queue_agent_check(), "The first check-in is queued.")
	TEST_ASSERT(!front_desk.queue_agent_check(), "The second one, right after, is not.")
	var/planner_notes = 0
	for(var/datum/ai_api_event/event as anything in planner.events)
		if(event.kind == AI_API_EVENT_AGENT_CHECK)
			planner_notes++
	TEST_ASSERT_EQUAL(planner_notes, 1, "The planner must get exactly one check-in.")
	for(var/datum/ai_api_event/event as anything in front_desk.events)
		TEST_ASSERT_NOTEQUAL(event.kind, AI_API_EVENT_AGENT_CHECK, "The front desk must get no check-in.")
	ai_api_tiers_test_release(front_desk, planner)
