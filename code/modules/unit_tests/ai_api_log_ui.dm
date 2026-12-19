/// Checks that the live activity log only sends new entries, pages back, and refuses people without access.
/datum/unit_test/ai_api_log_ui

/datum/unit_test/ai_api_log_ui/Run()
	var/datum/ai_api_activity_log/log = new()
	var/datum/ai_api_activity_log_ui/log_ui = new(log)
	log.add("AI", AI_API_ACTIVITY_SAY, "first")
	log.add("Cyborg", AI_API_ACTIVITY_EVENT, "second")
	log_ui.sync_ids()
	var/list/sent = log_ui.take_new_entries()
	TEST_ASSERT_EQUAL(length(sent), 2, "The first update must send the existing entries.")
	TEST_ASSERT_EQUAL(length(log_ui.take_new_entries()), 0, "An update with no new entries must send nothing.")
	log.add("AI", AI_API_ACTIVITY_SAY, "third")
	log_ui.sync_ids()
	sent = log_ui.take_new_entries()
	TEST_ASSERT_EQUAL(length(sent), 1, "Only the new entry must be sent.")
	var/list/newest = sent[1]
	TEST_ASSERT_EQUAL(newest["text"], "third", "The new entry must be the one added.")
	TEST_ASSERT_EQUAL(jointext(log_ui.sources, ","), "AI,Cyborg", "Sources must be listed in the order first seen.")

	var/datum/ai_api_activity_log/big_log = new()
	var/datum/ai_api_activity_log_ui/paged_ui = new(big_log)
	for(var/i in 1 to AI_API_LOG_UI_PAGE_SIZE + 10)
		big_log.add("AI", AI_API_ACTIVITY_EVENT, "entry [i]")
	paged_ui.sync_ids()
	TEST_ASSERT_EQUAL(length(paged_ui.take_new_entries()), AI_API_LOG_UI_PAGE_SIZE, "The first update must be capped to one page.")
	TEST_ASSERT(paged_ui.has_older_entries(), "Entries older than the first page must be reported.")
	paged_ui.prepare_older_page()
	TEST_ASSERT_EQUAL(length(paged_ui.pending_older), 10, "Loading older must send the remaining entries.")
	TEST_ASSERT(!paged_ui.has_older_entries(), "No older entries must remain after paging back to the start.")

	var/mob/living/carbon/human/nobody = allocate(/mob/living/carbon/human/consistent)
	TEST_ASSERT_EQUAL(GLOB.ai_api_activity_log_state.can_use_topic(log_ui, nobody), UI_CLOSE, "A user who is neither owner nor admin must not get access.")
	TEST_ASSERT_EQUAL(length(log_ui.ui_data(nobody)), 0, "A user who is neither owner nor admin must get no entries.")
