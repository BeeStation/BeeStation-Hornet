/// Real directory the memory summary test uses instead of the real memories.
#define AI_API_FOLLOWUP_MEMORY_ROOT "data/ai_api/unit_test_memory_summary"

/// Checks that the supermatter checklist watch queues one event when a step changes, and only then.
/datum/unit_test/ai_api_supermatter_watch
	parent_type = /datum/unit_test/ai_api_supermatter_checklist

/datum/unit_test/ai_api_supermatter_watch/Run()
	build_engine()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	pump.set_is_operational(TRUE)
	bypass.set_is_operational(TRUE)
	bypass.set_on(FALSE)
	pump.set_on(TRUE)
	pump.target_pressure = MAX_OUTPUT_PRESSURE
	var/datum/ai_api_sm_watch/watch = new(brain, crystal)
	watch.start(brain)
	TEST_ASSERT_EQUAL(brain.sm_watch, watch, "Starting a watch must attach it to the brain.")
	watch.check(brain, crystal)
	TEST_ASSERT_EQUAL(length(brain.events), 0, "An unchanged checklist must queue no event.")
	pump.set_on(FALSE)
	watch.check(brain, crystal)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A step changing must queue exactly one event.")
	var/datum/ai_api_event/event = brain.events[1]
	TEST_ASSERT(findtext(event.text, "Injection pumps now MISSING"), "The event must name the step and its new status: [event.text]")
	TEST_ASSERT_EQUAL(event.priority, AI_API_PRIORITY_LOW, "A checklist change is low priority.")
	watch.check(brain, crystal)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "The same state again must queue no further event.")
	var/datum/ai_api_sm_watch/second = new(brain, crystal)
	second.start(brain)
	TEST_ASSERT(QDELETED(watch), "A new watch must replace and end the old one.")
	second.stop()
	TEST_ASSERT_NULL(brain.sm_watch, "Stopping a watch must release it from the brain.")

/// Checks that a burst of law changes becomes one event, even if an earlier one is still unread.
/datum/unit_test/ai_api_law_change_burst

/datum/unit_test/ai_api_law_change_burst/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	brain.queue_event(AI_API_EVENT_LAW_CHANGE, "an unread older change")
	for(var/i in 1 to 5)
		brain.on_laws_changed(ai, FALSE)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "Law changes must not queue an event until the burst ends.")
	TEST_ASSERT_NOTNULL(brain.law_change_timer, "A law change must plan the single event.")
	brain.report_law_change()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A burst must leave exactly one law_change event, merging the unread one.")
	var/datum/ai_api_event/event = brain.events[1]
	TEST_ASSERT_EQUAL(event.kind, AI_API_EVENT_LAW_CHANGE, "The remaining event must be the law change.")
	TEST_ASSERT_NULL(brain.law_change_timer, "Reporting must clear the timer.")

/// Checks that the memory summary line lists the files with their sizes.
/datum/unit_test/ai_api_memory_summary

/datum/unit_test/ai_api_memory_summary/Destroy()
	fdel("[AI_API_FOLLOWUP_MEMORY_ROOT]/")
	return ..()

/datum/unit_test/ai_api_memory_summary/Run()
	fdel("[AI_API_FOLLOWUP_MEMORY_ROOT]/")
	var/datum/ai_api_memory_store/store = new(AI_API_FOLLOWUP_MEMORY_ROOT)
	TEST_ASSERT_EQUAL(store.get_summary_line(), "", "An empty memory has no summary line.")
	store.write_file("/memories/sm_map_notes.md", ai_api_memory_test_filler(2100))
	store.write_file("/memories/round/plan.md", "x")
	var/line = store.get_summary_line()
	TEST_ASSERT(findtext(line, "Memory files:"), "The line must start with its label: [line]")
	TEST_ASSERT(findtext(line, "sm_map_notes.md (2.0K)"), "The line must name a file with its size: [line]")
	TEST_ASSERT(findtext(line, "round/plan.md (0.0K)"), "The line must name files in folders: [line]")

#undef AI_API_FOLLOWUP_MEMORY_ROOT
