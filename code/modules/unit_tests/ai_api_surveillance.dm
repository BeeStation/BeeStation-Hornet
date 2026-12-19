/// Ckey given to speakers that count as players.
#define AI_API_SURVEILLANCE_TEST_CKEY "ai_api_surveillance_test"
/// A line that talks about the AI.
#define AI_API_SURVEILLANCE_TEST_MENTION "I think the AI is rogue"
/// A line that does not.
#define AI_API_SURVEILLANCE_TEST_PLAIN "Anyone seen the captain?"

/// An AI whose brain listens through an intercom, far from the speaker.
/datum/unit_test/ai_api_surveillance_base
	abstract_type = /datum/unit_test/ai_api_surveillance_base
	var/mob/living/silicon/ai/ai
	var/datum/ai_api_brain/ai/brain
	var/obj/item/radio/intercom/intercom
	var/mob/living/carbon/human/speaker

/datum/unit_test/ai_api_surveillance_base/Run()
	ai = allocate_ai_api_test_ai()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	intercom = allocate(/obj/item/radio/intercom, run_loc_floor_top_right)
	intercom.set_on(TRUE)
	intercom.set_broadcasting(FALSE)
	intercom.set_listening(FALSE)
	speaker = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	// Far from the speaker, so the AI does not hear the speech itself.
	ai.forceMove(locate(run_loc_floor_top_right.x > world.maxx / 2 ? 1 : world.maxx, run_loc_floor_top_right.y, run_loc_floor_top_right.z))

/datum/unit_test/ai_api_surveillance_base/Destroy()
	brain?.clear_intercom_taps()
	brain?.pawn = null
	speaker?.ckey = null
	return ..()

/// Sends what the intercom's hearing signal sends when the speaker talks near it.
/datum/unit_test/ai_api_surveillance_base/proc/speak_near_intercom(text)
	SEND_SIGNAL(intercom, COMSIG_MOVABLE_HEAR, list(speaker, /datum/language/common, text, null, list(), list(), 0))

/// Turning an intercom on and off through the tools changes its microphone with the radio's procs and restores it.
/datum/unit_test/ai_api_surveillance_base/toggle

/datum/unit_test/ai_api_surveillance_base/toggle/Run()
	. = ..()
	brain.tap_intercom(intercom, "Test intercom")
	TEST_ASSERT(intercom.get_broadcasting() && intercom.get_listening(), "Tapping an intercom must switch its microphone and speaker on.")
	var/datum/ai_api_tool/awareness/control/list_listening/lister = allocate(/datum/ai_api_tool/awareness/control/list_listening)
	var/datum/ai_api_tool_result/result = lister.execute(brain, list())
	TEST_ASSERT(!result.is_error && findtext(result.text, "Test intercom"), "list_listening must name the tapped intercom.")
	var/datum/ai_api_tool/awareness/control/listen_intercom/tool = allocate(/datum/ai_api_tool/awareness/control/listen_intercom)
	result = tool.execute(brain, list("intercom" = "Test", "enabled" = FALSE))
	TEST_ASSERT(!result.is_error, "Turning off a tapped intercom must succeed, got: [result.text]")
	TEST_ASSERT(!intercom.get_broadcasting() && !intercom.get_listening(), "Turning the intercom off must restore its microphone and speaker.")
	TEST_ASSERT(!length(brain.tapped_intercoms), "A turned off intercom must no longer be listed.")

/// Speech from a player near a tapped intercom reaches the brain, and speech from an NPC does not.
/datum/unit_test/ai_api_surveillance_base/hearing

/datum/unit_test/ai_api_surveillance_base/hearing/Run()
	. = ..()
	brain.tap_intercom(intercom, "Test intercom")
	speak_near_intercom(AI_API_SURVEILLANCE_TEST_PLAIN)
	TEST_ASSERT_EQUAL(length(brain.events), 0, "Speech from an NPC must produce no event.")
	speaker.ckey = AI_API_SURVEILLANCE_TEST_CKEY
	speak_near_intercom(AI_API_SURVEILLANCE_TEST_PLAIN)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "Speech from a player near a tapped intercom must queue one event.")
	var/datum/ai_api_event/event = brain.events[1]
	TEST_ASSERT(findtext(event.text, "via=\"intercom\"") && findtext(event.text, "Test intercom"), "The event must say it came through the intercom.")
	TEST_ASSERT(!findtext(event.text, "mentions_you"), "Speech that does not mention the AI must not be marked.")
	brain.untap_intercom("Test intercom")
	speak_near_intercom(AI_API_SURVEILLANCE_TEST_PLAIN)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "An intercom that is no longer tapped must queue nothing.")

/// Speech that mentions the AI is marked and goes first, and keywords match whole words only.
/datum/unit_test/ai_api_surveillance_base/mention

/datum/unit_test/ai_api_surveillance_base/mention/Run()
	. = ..()
	brain.tap_intercom(intercom, "Test intercom")
	speaker.ckey = AI_API_SURVEILLANCE_TEST_CKEY
	speak_near_intercom(AI_API_SURVEILLANCE_TEST_PLAIN)
	speak_near_intercom(AI_API_SURVEILLANCE_TEST_MENTION)
	TEST_ASSERT_EQUAL(length(brain.events), 2, "Both lines must be queued.")
	var/datum/ai_api_event/first = brain.events[1]
	TEST_ASSERT(findtext(first.text, "mentions_you=\"true\""), "The line that mentions the AI must be marked and first in the queue.")
	TEST_ASSERT(brain.mentions_me("The CARD, now!"), "Keywords must match ignoring case and punctuation.")
	TEST_ASSERT(!brain.mentions_me("That cardigan is nice and the lawn is green"), "Keywords must match whole words only.")

/// Unknown intercoms give an error that says what to do.
/datum/unit_test/ai_api_surveillance_base/unknown

/datum/unit_test/ai_api_surveillance_base/unknown/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/listen_intercom/tool = allocate(/datum/ai_api_tool/awareness/control/listen_intercom)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("intercom" = "zzz no such thing", "enabled" = TRUE))
	TEST_ASSERT(result.is_error, "Listening through an intercom that does not exist must fail.")
	brain.tap_intercom(intercom, "Test intercom")
	result = tool.execute(brain, list("intercom" = "zzz no such thing", "enabled" = FALSE))
	TEST_ASSERT(result.is_error && findtext(result.text, "Test intercom"), "Turning off an unknown intercom must list the ones you listen through.")
	result = tool.execute(brain, list("intercom" = "Test"))
	TEST_ASSERT(result.is_error && findtext(result.text, "enabled"), "A missing enabled argument must be named in the error.")

#undef AI_API_SURVEILLANCE_TEST_CKEY
#undef AI_API_SURVEILLANCE_TEST_MENTION
#undef AI_API_SURVEILLANCE_TEST_PLAIN

/// Stealth mode tunes the intercom to AI Private with the speaker off, reports speech once, and ending the tap restores everything.
/datum/unit_test/ai_api_surveillance_base/stealth

/datum/unit_test/ai_api_surveillance_base/stealth/Run()
	. = ..()
	var/old_frequency = intercom.get_frequency()
	brain.tap_intercom(intercom, "Test intercom", TRUE)
	TEST_ASSERT_EQUAL(intercom.get_frequency(), FREQ_AI_PRIVATE, "A stealth tap must tune the intercom to AI Private.")
	TEST_ASSERT(intercom.get_broadcasting() && !intercom.get_listening(), "A stealth tap must turn the microphone on and the speaker off.")
	speaker.ckey = "ai_api_surveillance_test"
	TEST_ASSERT(brain.is_covered_by_stealth_tap(speaker), "A speaker near a stealth intercom must be covered, so its AI Private copy is not reported twice.")
	brain.hear_speech(speaker, /datum/language/common, "hello", FREQ_AI_PRIVATE)
	TEST_ASSERT_EQUAL(length(brain.events), 0, "The AI Private copy of speech heard by a stealth intercom must queue nothing.")
	brain.untap_intercom("Test intercom")
	TEST_ASSERT_EQUAL(intercom.get_frequency(), old_frequency, "Ending the tap must restore the frequency.")
	TEST_ASSERT(!intercom.get_broadcasting() && !intercom.get_listening(), "Ending the tap must restore the microphone and speaker.")
	speaker.ckey = null
