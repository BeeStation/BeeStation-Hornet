/// A law change notice is not queued as chat for a brain that is told by an event, but a tool that asks for the laws still gets them.
/datum/unit_test/ai_api_unlinked_law_feedback

/datum/unit_test/ai_api_unlinked_law_feedback/Run()
	var/datum/ai_api_brain/feedback_test_brain/brain = allocate(/datum/ai_api_brain/feedback_test_brain)
	brain.note_feedback("The airlock is bolted.")
	brain.note_feedback("<b>Your laws have been changed.</b>")
	brain.note_feedback("<b>Obey these laws:</b>")
	brain.note_feedback("1. Protect the crew.")
	TEST_ASSERT_EQUAL(length(brain.idle_feedback.lines), 1, "The law notice, the header and the law lines of the same tick must be dropped.")
	brain.begin_tool_feedback()
	brain.note_feedback("<b>Obey these laws:</b>")
	TEST_ASSERT_EQUAL(length(brain.tool_feedback.lines), 1, "Laws a tool asked for must be kept.")

/// A cyborg with no AI has the self version of set_duties and it stores on itself; a linked cyborg does not have it and keeps its AI's duties.
/datum/unit_test/ai_api_unlinked_duties

/datum/unit_test/ai_api_unlinked_duties/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	ai.ai_api_brain = front_desk
	var/mob/living/silicon/robot/linked = ai_api_planner_link_test_cyborg(src, ai)
	var/mob/living/silicon/robot/loose = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg/loose_brain = allocate(/datum/ai_api_brain/cyborg)
	loose.set_connected_ai(null) // A new cyborg links itself to the active AI.
	loose_brain.pawn = loose
	loose.ai_api_brain = loose_brain
	TEST_ASSERT(/datum/ai_api_tool/set_duties/own in loose_brain.get_tool_types(), "A cyborg with no AI must have set_duties.")
	TEST_ASSERT(!(/datum/ai_api_tool/set_duties/own in linked.ai_api_brain.get_tool_types()), "A linked cyborg must not have the self version.")
	var/datum/ai_api_tool/set_duties/own/tool = allocate(/datum/ai_api_tool/set_duties/own)
	var/datum/ai_api_tool_result/result = tool.execute(loose_brain, list("duties" = list(list("text" = "Check the lights."))))
	TEST_ASSERT(!result.is_error, "A cyborg with no AI must set its duties: [result.text]")
	TEST_ASSERT_EQUAL(length(loose_brain.duties), 1, "The duty must be stored on the cyborg.")
	TEST_ASSERT(findtext(loose_brain.get_duties_section(), "Check the lights."), "The duty must show in its context: [loose_brain.get_duties_section()]")
	TEST_ASSERT(tool.execute(linked.ai_api_brain, list("duties" = list(list("text" = "Nope.")))).is_error, "A linked cyborg must be refused.")
	TEST_ASSERT_EQUAL(length(linked.ai_api_brain.duties), 0, "A linked cyborg must store nothing.")
	loose_brain.pawn = null
	loose.ai_api_brain = null
	ai_api_planner_link_test_release(ai, front_desk, planner, list(linked))
