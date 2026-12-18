/// An AI played by a brain, and a machine that speaks to it.
/datum/unit_test/ai_api_machine_alerts
	abstract_type = /datum/unit_test/ai_api_machine_alerts
	var/mob/living/silicon/ai/ai
	var/datum/ai_api_brain/ai/brain
	var/obj/machinery/computer/robotics/console

/datum/unit_test/ai_api_machine_alerts/Run()
	ai = allocate_ai_api_test_ai()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	ai.ai_api_brain = brain
	console = allocate(/obj/machinery/computer/robotics, run_loc_floor_bottom_left)

/datum/unit_test/ai_api_machine_alerts/Destroy()
	ai?.ai_api_brain = null
	brain?.pawn = null
	return ..()

/// A machine's radio line is queued and marked as coming from a machine.
/datum/unit_test/ai_api_machine_alerts/machine_line

/datum/unit_test/ai_api_machine_alerts/machine_line/Run()
	. = ..()
	brain.hear_speech(console, /datum/language/common, "ALERT: UNAUTHORIZED UPLOAD KEY EXTRACTION AT Hallway", FREQ_COMMON)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A machine's line on a station channel must be queued.")
	var/datum/ai_api_event/heard = brain.events[1]
	TEST_ASSERT(findtext(heard.to_text(), "machine=\"true\""), "The event must be marked as coming from a machine, got: [heard.to_text()]")
	TEST_ASSERT(findtext(heard.to_text(), "UPLOAD KEY EXTRACTION"), "The event must hold the alert text, got: [heard.to_text()]")

/// A machine's line on a channel that is not a station channel, and the arrivals announcer, are not queued.
/datum/unit_test/ai_api_machine_alerts/excluded

/datum/unit_test/ai_api_machine_alerts/excluded/Run()
	. = ..()
	brain.hear_speech(console, /datum/language/common, "ALERT: something", FREQ_SYNDICATE)
	TEST_ASSERT_EQUAL(length(brain.events), 0, "A machine on a channel that is not a station channel must not be queued.")
	var/obj/machinery/announcement_system/announcer = allocate(/obj/machinery/announcement_system, run_loc_floor_bottom_left)
	brain.hear_speech(announcer, /datum/language/common, "Bob has arrived.", FREQ_COMMON)
	TEST_ASSERT_EQUAL(length(brain.events), 0, "The arrivals announcer must not be queued.")

/// A mob without a player is still not queued.
/datum/unit_test/ai_api_machine_alerts/npc_ignored

/datum/unit_test/ai_api_machine_alerts/npc_ignored/Run()
	. = ..()
	var/mob/living/carbon/human/npc = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	brain.hear_speech(npc, /datum/language/common, "Hello there.", FREQ_COMMON)
	TEST_ASSERT_EQUAL(length(brain.events), 0, "Radio from a mob without a player must not be queued.")

/// A repeated alert is queued once with the latest value, and one machine queues only a few different alerts per window.
/datum/unit_test/ai_api_machine_alerts/rate_limit

/datum/unit_test/ai_api_machine_alerts/rate_limit/Run()
	. = ..()
	brain.hear_speech(console, /datum/language/common, "Crystal integrity: 41%", FREQ_ENGINEERING)
	brain.hear_speech(console, /datum/language/common, "Crystal integrity: 40%", FREQ_ENGINEERING)
	brain.hear_speech(console, /datum/language/common, "Crystal integrity: 39%", FREQ_ENGINEERING)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A repeated alert must collapse into one event.")
	var/datum/ai_api_event/latest = brain.events[1]
	TEST_ASSERT(findtext(latest.text, "39%"), "The event must hold the latest value, got: [latest.text]")
	brain.hear_speech(console, /datum/language/common, "Second alert", FREQ_ENGINEERING)
	brain.hear_speech(console, /datum/language/common, "Third alert", FREQ_ENGINEERING)
	brain.hear_speech(console, /datum/language/common, "Fourth alert", FREQ_ENGINEERING)
	TEST_ASSERT_EQUAL(length(brain.events), AI_API_SILICON_MACHINE_ALERT_BURST, "One machine must queue at most [AI_API_SILICON_MACHINE_ALERT_BURST] different alerts per window.")

/// A station announcement reaches the AI, escaped, and a repeat is collapsed.
/datum/unit_test/ai_api_machine_alerts/announcement

/datum/unit_test/ai_api_machine_alerts/announcement/Run()
	. = ..()
	SSai_api.register_brain(brain)
	ai_api_relay_announcement("Priority <b>Announcement</b>", "Shuttle \"called\"")
	SSai_api.unregister_brain(brain)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "An announcement must reach the AI.")
	var/datum/ai_api_event/heard = brain.events[1]
	TEST_ASSERT(findtext(heard.to_text(), "<announcement title=\"Priority &lt;b&gt;Announcement"), "The announcement must be marked and its title escaped, got: [heard.to_text()]")
	TEST_ASSERT(findtext(heard.to_text(), "Shuttle &quot;called&quot;"), "The announcement text must be escaped, got: [heard.to_text()]")
