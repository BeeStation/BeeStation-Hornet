/// Name of the test cyborg. No other cyborg has either word.
#define AI_API_CYBORG_TEST_NAME "Quasar 4471"

/// Spawns a cyborg with a brain pointed at it for the cyborg brain tests.
/datum/unit_test/ai_api_cyborg_brain
	abstract_type = /datum/unit_test/ai_api_cyborg_brain
	/// The cyborg the brain plays.
	var/mob/living/silicon/robot/robot
	/// The brain that plays it.
	var/datum/ai_api_brain/cyborg/brain
	/// Somebody to talk to the cyborg.
	var/mob/living/carbon/human/speaker

/datum/unit_test/ai_api_cyborg_brain/Run()
	robot = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	TEST_ASSERT(!QDELETED(robot), "The test cyborg deleted itself while initialising.")
	robot.real_name = AI_API_CYBORG_TEST_NAME
	speaker = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = robot

/datum/unit_test/ai_api_cyborg_brain/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	brain?.pawn = null
	return ..()

/// Checks which AI Private lines are meant for the cyborg.
/datum/unit_test/ai_api_cyborg_brain/address_filter

/datum/unit_test/ai_api_cyborg_brain/address_filter/Run()
	. = ..()
	TEST_ASSERT(brain.is_addressed_to_me(speaker, "Quasar 4471, report in."), "The full name must address the cyborg.")
	TEST_ASSERT(brain.is_addressed_to_me(speaker, "QUASAR: come here"), "A unique word of the name must address the cyborg, whatever its case.")
	TEST_ASSERT(brain.is_addressed_to_me(speaker, "All cyborgs, hold position."), "\"all cyborgs\" must address every cyborg.")
	TEST_ASSERT(brain.is_addressed_to_me(speaker, "all units stand by"), "\"all units\" must address every cyborg.")
	TEST_ASSERT(!brain.is_addressed_to_me(speaker, "Nova 12, go to medbay."), "Another cyborg's name must not address this cyborg.")
	TEST_ASSERT(!brain.is_addressed_to_me(speaker, "Quasarian 44712, go to medbay."), "Names are matched as whole words.")
	TEST_ASSERT(!brain.is_addressed_to_me(speaker, "Hello everyone."), "Unaddressed chatter must not reach the cyborg.")

/// Checks that only AI Private lines that concern the cyborg are queued.
/datum/unit_test/ai_api_cyborg_brain/radio_queue

/datum/unit_test/ai_api_cyborg_brain/radio_queue/Run()
	. = ..()
	var/language = /datum/language/common
	brain.hear_speech(speaker, language, "Hello everyone.", FREQ_AI_PRIVATE)
	brain.hear_speech(speaker, language, "Quasar 4471, report in.", FREQ_COMMON)
	TEST_ASSERT_EQUAL(length(brain.events), 0, "Unaddressed AI Private lines and other channels must be ignored.")
	brain.hear_speech(speaker, language, "Quasar 4471, report in.", FREQ_AI_PRIVATE)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A line that names the cyborg on AI Private must be queued.")

/// Checks that the context block holds the laws of the cyborg.
/datum/unit_test/ai_api_cyborg_brain/context

/datum/unit_test/ai_api_cyborg_brain/context/Run()
	. = ..()
	robot.laws_sanity_check()
	var/context = brain.get_trailing_context()
	var/list/law_lines = robot.laws.get_law_list(include_zeroth = TRUE, show_numbers = TRUE, render_html = FALSE)
	TEST_ASSERT(length(law_lines), "A fresh cyborg should have laws.")
	for(var/law_line in law_lines)
		TEST_ASSERT(findtext(context, law_line), "The context block is missing the law: [law_line]")

/// Checks that cyborgs use their own model and the AI keeps the main one.
/datum/unit_test/ai_api_cyborg_brain/model

/datum/unit_test/ai_api_cyborg_brain/model/Run()
	. = ..()
	TEST_ASSERT_EQUAL(brain.get_model(), SSai_api.cyborg_model, "A cyborg brain must use the cyborg model.")
	var/datum/ai_api_brain/ai/ai_brain = allocate(/datum/ai_api_brain/ai)
	TEST_ASSERT_EQUAL(ai_brain.get_model(), SSai_api.model, "An AI brain must use the main model.")
	TEST_ASSERT(SSai_api.set_cyborg_model("not a model!"), "An invalid cyborg model id must be rejected.")

#undef AI_API_CYBORG_TEST_NAME
