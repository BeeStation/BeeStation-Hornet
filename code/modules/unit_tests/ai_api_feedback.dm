/// A brain that is always allowed to act, with no mob, for feedback tests.
/datum/ai_api_brain/feedback_test_brain

/datum/ai_api_brain/feedback_test_brain/can_act()
	return TRUE

/// Chat sent to a clientless AI or robot with a brain reaches the brain, as plain text.
/datum/unit_test/ai_api_feedback_capture

/datum/unit_test/ai_api_feedback_capture/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/datum/ai_api_brain/ai/ai_brain = allocate(/datum/ai_api_brain/ai)
	ai_brain.attach(ai)
	to_chat(ai, "<span class='warning'>The airlock is <b>bolted</b>.</span>")
	TEST_ASSERT_EQUAL(ai_brain.idle_feedback.lines[1], "The airlock is bolted.", "The AI's brain must receive the chat as plain text.")
	ai_brain.detach("test")

	var/mob/living/silicon/robot/robot = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg/robot_brain = allocate(/datum/ai_api_brain/cyborg)
	robot_brain.attach(robot)
	to_chat(list(robot), "You need more power.")
	TEST_ASSERT_EQUAL(robot_brain.idle_feedback.lines[1], "You need more power.", "A target list must reach the robot's brain.")
	robot_brain.detach("test")

/// Duplicates collapse, noise is dropped, and the buffer stays within its caps.
/datum/unit_test/ai_api_feedback_buffer

/datum/unit_test/ai_api_feedback_buffer/Run()
	var/datum/ai_api_brain/feedback_test_brain/brain = allocate(/datum/ai_api_brain/feedback_test_brain)
	brain.note_feedback("Same line.")
	brain.note_feedback("Same line.")
	brain.note_feedback("<i>   </i>")
	brain.note_feedback("You hear a distant bang.")
	TEST_ASSERT_EQUAL(length(brain.idle_feedback.lines), 1, "A repeat, an empty line and noise must not be kept.")
	for(var/i in 1 to AI_API_FEEDBACK_MAX_LINES * 2)
		brain.note_feedback("Line [i]")
	TEST_ASSERT(length(brain.idle_feedback.lines) <= AI_API_FEEDBACK_MAX_LINES, "The buffer must not exceed the line cap.")
	TEST_ASSERT_EQUAL(brain.idle_feedback.lines[length(brain.idle_feedback.lines)], "Line [AI_API_FEEDBACK_MAX_LINES * 2]", "The newest line must be kept.")
	var/long_line = ""
	for(var/i in 1 to AI_API_FEEDBACK_MAX_LINE_LENGTH * 2)
		long_line += "x"
	brain.note_feedback(long_line)
	TEST_ASSERT(brain.idle_feedback.chars <= AI_API_FEEDBACK_MAX_CHARS, "The buffer must not exceed the character cap.")
	TEST_ASSERT(length(brain.idle_feedback.lines[length(brain.idle_feedback.lines)]) <= AI_API_FEEDBACK_MAX_LINE_LENGTH, "One line must not exceed the line length cap.")

/// Chat during a tool is appended to its result, and chat outside one becomes a feedback event.
/datum/unit_test/ai_api_feedback_delivery

/datum/unit_test/ai_api_feedback_delivery/Run()
	var/datum/ai_api_brain/feedback_test_brain/brain = allocate(/datum/ai_api_brain/feedback_test_brain)
	brain.note_feedback("Before the tool.")
	brain.begin_tool_feedback()
	brain.note_feedback("During the tool.")
	var/datum/ai_api_tool_result/result = new /datum/ai_api_tool_result("Done.")
	brain.end_tool_feedback(result)
	TEST_ASSERT(findtext(result.text, "During the tool."), "Chat during the tool must be appended to its result.")
	TEST_ASSERT(!findtext(result.text, "Before the tool."), "Chat from before the tool must not be in its result.")
	brain.queue_feedback_event()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "Chat from outside a tool must become one event.")
	var/datum/ai_api_event/event = brain.events[1]
	TEST_ASSERT_EQUAL(event.kind, AI_API_EVENT_FEEDBACK, "The event must be a feedback event.")
	TEST_ASSERT(findtext(event.text, "Before the tool."), "The event must hold the earlier chat.")
