/// Ckey given to the test speakers, so the brains treat them as players. No client has it.
#define AI_API_BINARY_TEST_CKEY "aiapibinarytest"
/// Name of the test cyborg. No other cyborg has either word.
#define AI_API_BINARY_TEST_BORG_NAME "Quasar 4471"
/// A line addressed to the test cyborg.
#define AI_API_BINARY_TEST_ORDER "Quasar 4471, report in."

/// An AI and a cyborg linked to it, both played by brains that the subsystem knows.
/datum/unit_test/ai_api_binary
	abstract_type = /datum/unit_test/ai_api_binary
	var/mob/living/silicon/ai/ai
	var/mob/living/silicon/robot/robot
	var/datum/ai_api_brain/ai/ai_brain
	var/datum/ai_api_brain/cyborg/borg_brain
	/// A silicon that is linked to nobody here.
	var/mob/living/silicon/robot/stranger

/datum/unit_test/ai_api_binary/Run()
	ai = allocate_ai_api_test_ai()
	robot = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	robot.real_name = AI_API_BINARY_TEST_BORG_NAME
	robot.connected_ai = ai
	stranger = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	stranger.set_connected_ai(null) // A new cyborg links itself to an AI on spawn.
	stranger.lawupdate = FALSE
	stranger.ckey = AI_API_BINARY_TEST_CKEY
	ai_brain = allocate(/datum/ai_api_brain/ai)
	ai_brain.pawn = ai
	ai.ai_api_brain = ai_brain // Makes its speech count as a player's.
	borg_brain = allocate(/datum/ai_api_brain/cyborg)
	borg_brain.pawn = robot
	SSai_api.register_brain(ai_brain)
	SSai_api.register_brain(borg_brain)

/datum/unit_test/ai_api_binary/Destroy()
	SSai_api.unregister_brain(ai_brain)
	SSai_api.unregister_brain(borg_brain)
	ai?.ai_api_brain = null
	ai_brain?.pawn = null
	borg_brain?.pawn = null
	stranger?.ckey = null
	return ..()

/// A message the AI sends with say_radio on Binary reaches the cyborg's brain, marked as coming from its AI.
/datum/unit_test/ai_api_binary/ai_to_cyborg

/datum/unit_test/ai_api_binary/ai_to_cyborg/Run()
	. = ..()
	TEST_ASSERT(AI_API_BINARY_CHANNEL in ai_brain.get_channel_names(), "The AI must be able to speak on Binary.")
	var/datum/ai_api_tool/silicon_speech/say_radio/tool = allocate(/datum/ai_api_tool/silicon_speech/say_radio)
	var/datum/ai_api_tool_result/result = tool.execute(ai_brain, list("channel" = AI_API_BINARY_CHANNEL, "message" = AI_API_BINARY_TEST_ORDER, "to" = AI_API_BINARY_TEST_BORG_NAME))
	TEST_ASSERT(!result.is_error, "Speaking on Binary must succeed, got: [result.text]")
	TEST_ASSERT_EQUAL(length(borg_brain.events), 1, "The cyborg brain must get the binary line from its AI.")
	var/datum/ai_api_event/heard = borg_brain.events[1]
	var/event_text = heard.to_text()
	TEST_ASSERT(findtext(event_text, "<binary") && findtext(event_text, AI_API_BINARY_LINK_OWN_AI), "The event must say it came over binary from your AI, got: [event_text]")

/// A cyborg's line reaches the AI's brain, marked as one of its cyborgs.
/datum/unit_test/ai_api_binary/cyborg_to_ai

/datum/unit_test/ai_api_binary/cyborg_to_ai/Run()
	. = ..()
	robot.robot_talk("On my way.")
	TEST_ASSERT_EQUAL(length(ai_brain.events), 0, "A cyborg without a player is not worth hearing, so nothing is queued.")
	robot.ckey = AI_API_BINARY_TEST_CKEY
	robot.robot_talk("On my way.")
	robot.ckey = null
	TEST_ASSERT_EQUAL(length(ai_brain.events), 1, "The AI brain must get the binary line of its cyborg.")
	var/datum/ai_api_event/heard = ai_brain.events[1]
	TEST_ASSERT(findtext(heard.to_text(), AI_API_BINARY_LINK_OWN_CYBORG), "The event must mark a slaved cyborg.")

/// A silicon that is not linked to the AI is marked as such, for both kinds of brain.
/datum/unit_test/ai_api_binary/unlinked_silicon

/datum/unit_test/ai_api_binary/unlinked_silicon/Run()
	. = ..()
	stranger.robot_talk(AI_API_BINARY_TEST_ORDER)
	TEST_ASSERT_EQUAL(length(ai_brain.events), 1, "The AI brain must get the line of a silicon that is not linked to it.")
	TEST_ASSERT_EQUAL(length(borg_brain.events), 1, "The cyborg brain must get a line from another silicon that names it.")
	var/datum/ai_api_event/ai_heard = ai_brain.events[1]
	var/datum/ai_api_event/borg_heard = borg_brain.events[1]
	TEST_ASSERT(findtext(ai_heard.to_text(), AI_API_BINARY_LINK_OTHER_SILICON), "The AI event must mark the silicon as not linked.")
	TEST_ASSERT(findtext(borg_heard.to_text(), AI_API_BINARY_LINK_OTHER_SILICON), "The cyborg event must mark the silicon as not linked.")

/// A crew member cannot talk on or hear binary. A human cyborg's line has no route, because humans cannot address, so it wakes every Claude silicon.
/datum/unit_test/ai_api_binary/crew_and_chatter

/datum/unit_test/ai_api_binary/crew_and_chatter/Run()
	. = ..()
	var/mob/living/carbon/human/crew = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	TEST_ASSERT(!crew.binarycheck(), "A human without an implant must not hear binary.")
	stranger.robot_talk("Anyone there?")
	TEST_ASSERT_EQUAL(length(borg_brain.events), 1, "A human cyborg's Binary line without a route wakes a Claude cyborg.")
	TEST_ASSERT_EQUAL(length(ai_brain.events), 1, "A human cyborg's Binary line without a route wakes the Claude AI.")

#undef AI_API_BINARY_TEST_CKEY
#undef AI_API_BINARY_TEST_BORG_NAME
#undef AI_API_BINARY_TEST_ORDER
