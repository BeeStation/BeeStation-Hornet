/// Makes a crew human with a manifest record and a jumpsuit at the given sensor level.
/datum/unit_test/proc/allocate_crew_watch_human(sensor_mode, with_record = TRUE)
	var/mob/living/carbon/human/crew = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/under/color/grey/uniform = new(crew)
	uniform.has_sensor = HAS_SENSORS
	uniform.sensor_mode = sensor_mode
	crew.equip_to_slot_or_del(uniform, ITEM_SLOT_ICLOTHING)
	if(with_record)
		var/datum/record/crew/crew_record = allocate(/datum/record/crew)
		crew_record.name = crew.real_name
		crew_record.rank = "Test Assistant"
	return crew

/// Returns a brain playing a test AI that is listening for crew deaths.
/datum/unit_test/proc/allocate_crew_watch_brain()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = allocate_ai_api_test_ai()
	brain.register_crew_watch()
	return brain

/// Sends the signal living/death() sends, without killing the mob.
/datum/unit_test/proc/send_crew_watch_death(mob/living/carbon/human/crew)
	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_MOB_DEATH, crew, FALSE)

/// A crew member with suit sensors on who dies is reported once, and a second death signal is ignored.
/datum/unit_test/ai_api_crew_watch_death

/datum/unit_test/ai_api_crew_watch_death/Run()
	var/datum/ai_api_brain/ai/brain = allocate_crew_watch_brain()
	var/mob/living/carbon/human/crew = allocate_crew_watch_human(SENSOR_COORDS)
	send_crew_watch_death(crew)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A crew death with sensors on should queue exactly one event.")
	var/datum/ai_api_event/event = brain.events[1]
	TEST_ASSERT_EQUAL(event.kind, AI_API_EVENT_CREW, "The event should be a crew event.")
	TEST_ASSERT(findtext(event.text, "investigate"), "The event should tell the AI it may investigate.")
	TEST_ASSERT(findtext(event.text, "do not reveal"), "The event should tell the AI not to reveal hidden involvement.")
	send_crew_watch_death(crew)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A second death signal for the same person should queue nothing.")
	brain.unregister_crew_watch()

/// Without suit sensors the AI cannot know about a death.
/datum/unit_test/ai_api_crew_watch_sensors_off

/datum/unit_test/ai_api_crew_watch_sensors_off/Run()
	var/datum/ai_api_brain/ai/brain = allocate_crew_watch_brain()
	var/mob/living/carbon/human/crew = allocate_crew_watch_human(SENSOR_OFF)
	send_crew_watch_death(crew)
	TEST_ASSERT_EQUAL(length(brain.events), 0, "A death with sensors off should queue nothing.")
	brain.unregister_crew_watch()

/// A human without a manifest record is not crew.
/datum/unit_test/ai_api_crew_watch_not_crew

/datum/unit_test/ai_api_crew_watch_not_crew/Run()
	var/datum/ai_api_brain/ai/brain = allocate_crew_watch_brain()
	var/mob/living/carbon/human/stranger = allocate_crew_watch_human(SENSOR_COORDS, with_record = FALSE)
	send_crew_watch_death(stranger)
	TEST_ASSERT_EQUAL(length(brain.events), 0, "A human with no crew record should queue nothing.")
	brain.unregister_crew_watch()

/// A record that disappears from the manifest is reported once.
/datum/unit_test/ai_api_crew_watch_left_manifest

/datum/unit_test/ai_api_crew_watch_left_manifest/Run()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = allocate_ai_api_test_ai()
	var/datum/record/crew/crew_record = new
	crew_record.name = "Crew Watch Test"
	crew_record.rank = "Test Assistant"
	brain.crew_snapshot = brain.get_manifest_snapshot()
	qdel(crew_record)
	brain.check_manifest_changes()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A record leaving the manifest should queue one event.")
	var/datum/ai_api_event/event = brain.events[1]
	TEST_ASSERT(findtext(event.text, "cryosleep"), "The event should list innocent explanations.")
	brain.next_crew_check = 0
	brain.check_manifest_changes()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "The same person should not be reported twice.")
