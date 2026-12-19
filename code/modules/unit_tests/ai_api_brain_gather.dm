/// Checks that events wait for the gather window unless one is urgent, and that a first event restarts the window.
/datum/unit_test/ai_api_brain_gather

/datum/unit_test/ai_api_brain_gather/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	brain.queue_event(AI_API_EVENT_RADIO, "first line")
	TEST_ASSERT(!brain.is_gather_done(), "A single ordinary event must wait for the gather window.")
	brain.queue_event(AI_API_EVENT_RADIO, "second line")
	TEST_ASSERT(!brain.is_gather_done(), "A second event inside the window must not end it.")
	for(var/datum/ai_api_event/event as anything in brain.events)
		event.queued_at = REALTIMEOFDAY - AI_API_EVENT_GATHER_WINDOW
	TEST_ASSERT(brain.is_gather_done(), "Events go out once the window has passed.")

	var/datum/ai_api_brain/test_brain/urgent_brain = allocate(/datum/ai_api_brain/test_brain)
	urgent_brain.queue_event(AI_API_EVENT_DAMAGE, "hurt")
	TEST_ASSERT(urgent_brain.is_gather_done(), "Damage must start a request at once.")
	var/datum/ai_api_brain/test_brain/law_brain = allocate(/datum/ai_api_brain/test_brain)
	law_brain.queue_event(AI_API_EVENT_LAW_CHANGE, "laws")
	TEST_ASSERT(law_brain.is_gather_done(), "A law change must start a request at once.")
	var/datum/ai_api_brain/test_brain/mention_brain = allocate(/datum/ai_api_brain/test_brain)
	mention_brain.queue_event(AI_API_EVENT_RADIO, "<radio[AI_API_MENTION_ATTRIBUTE]>AI, open it</radio>")
	TEST_ASSERT(mention_brain.is_gather_done(), "A message that mentions the AI must start a request at once.")

/// Checks that the cleared-alarms summary is dropped as noise and the new-alarm summary is kept.
/datum/unit_test/ai_api_feedback_alarm_summary

/datum/unit_test/ai_api_feedback_alarm_summary/Run()
	TEST_ASSERT(ai_api_is_noise_feedback("--- ATMOSPHERE: 1 alarms cleared. - FIRE: 10 alarms cleared. - \[Show Alerts\]"), "A cleared-alarms summary is noise.")
	TEST_ASSERT(!ai_api_is_noise_feedback("--- ATMOSPHERE: 2 alarms detected. - \[Show Alerts\]"), "A new-alarm summary must be kept.")

/// Checks that an area name finds the area's APC or air alarm, and that a name nothing matches finds none.
/datum/unit_test/ai_api_area_devices

/datum/unit_test/ai_api_area_devices/Run()
	var/turf/spot = run_loc_floor_bottom_left
	var/obj/machinery/airalarm/alarm = allocate(/obj/machinery/airalarm, spot)
	var/datum/ai_api_tool/awareness/matcher = allocate(/datum/ai_api_tool/awareness/sight/search_view)
	var/area/spot_area = get_area(alarm)
	var/list/found = matcher.find_devices_by_area(spot_area.name, AI_API_AREA_DEVICE_TYPES)
	TEST_ASSERT(alarm in found, "The area's name must find the air alarm in it.")
	TEST_ASSERT(!length(matcher.find_devices_by_area("no such area zzz", AI_API_AREA_DEVICE_TYPES)), "A name no area has finds nothing.")
