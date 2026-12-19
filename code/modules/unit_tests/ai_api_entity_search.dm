/// Most people the cap test makes, more than AI_API_SEARCH_MAX_RESULTS.
#define AI_API_SEARCH_TEST_CROWD (AI_API_SEARCH_MAX_RESULTS + 3)

/// A search that counts the test floor as a viewable level, with the real camera check.
/datum/ai_api_work/entity_search/test_level

/datum/ai_api_work/entity_search/test_level/is_viewable_level(turf/spot)
	return TRUE

/// A search whose camera check answers as the test says, since the test map has no cameras.
/datum/ai_api_work/entity_search/test_view
	/// What every turf is said to be: shown by the cameras or not.
	var/shown = TRUE

/datum/ai_api_work/entity_search/test_view/is_viewable_level(turf/spot)
	return TRUE

/datum/ai_api_work/entity_search/test_view/is_turf_shown(turf/spot)
	return shown

/// Spawns an AI, its brain and the tool for the camera_search tests.
/datum/unit_test/ai_api_entity_search
	abstract_type = /datum/unit_test/ai_api_entity_search
	/// The AI that looks.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain
	/// The tool under test.
	var/datum/ai_api_tool/awareness/camera_search/tool

/datum/unit_test/ai_api_entity_search/Run()
	ai = allocate_ai_api_test_ai()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	ai.ai_api_brain = brain // The tools find the handles through the mob's brain.
	tool = allocate(/datum/ai_api_tool/awareness/camera_search)

/datum/unit_test/ai_api_entity_search/Destroy()
	ai?.ai_api_brain = null
	brain?.pawn = null
	return ..()

/// Returns a search of the kind with the terms, not yet run.
/datum/unit_test/ai_api_entity_search/proc/make_search(kind, list/names = list(), list/equipment = list(), search_type = /datum/ai_api_work/entity_search/test_view)
	var/datum/ai_api_work/entity_search/search = allocate(search_type)
	TEST_ASSERT(search.setup(brain, tool, ai, kind, names, equipment, list(), "test"), "setup must accept the kind [kind].")
	return search

/// Returns a search that looks only at the things given.
/datum/unit_test/ai_api_entity_search/proc/make_search_of(list/things, search_type = /datum/ai_api_work/entity_search/test_view)
	var/datum/ai_api_work/entity_search/search = make_search(AI_API_SEARCH_KIND_MOB, search_type = search_type)
	search.candidates = things
	return search

/// Returns a person standing on the test floor.
/datum/unit_test/ai_api_entity_search/proc/make_person(person_name)
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	person.name = person_name
	return person

/// Checks that kind, name and equipment each pick the right person, and that what the cameras do not show is not found.
/datum/unit_test/ai_api_entity_search/matching

/datum/unit_test/ai_api_entity_search/matching/Run()
	. = ..()
	var/mob/living/carbon/human/armed = make_person("Alpha Operative")
	var/mob/living/carbon/human/plain = make_person("Bravo Crew")
	var/obj/item/clothing/head/helmet/space/helmet = allocate(/obj/item/clothing/head/helmet/space)
	helmet.name = "blood-red hardsuit helmet"
	armed.equip_to_slot_or_del(helmet, ITEM_SLOT_HEAD)
	var/datum/ai_api_work/entity_search/search = make_search(AI_API_SEARCH_KIND_HUMAN, equipment = ai_api_search_terms("syndicate|blood-red"))
	TEST_ASSERT(SSai_api_work.run_to_completion(search), "The equipment search must finish.")
	TEST_ASSERT(armed in search.matches, "The person in the blood-red helmet must match the equipment.")
	TEST_ASSERT(!(plain in search.matches), "The person without it must not match.")
	search = make_search(AI_API_SEARCH_KIND_HUMAN, names = ai_api_search_terms("brav"))
	TEST_ASSERT(SSai_api_work.run_to_completion(search), "The name search must finish.")
	TEST_ASSERT(plain in search.matches, "A name fragment must find the person.")
	TEST_ASSERT(!(armed in search.matches), "Another name must not match.")
	search = make_search(AI_API_SEARCH_KIND_SILICON, names = ai_api_search_terms("alpha"))
	TEST_ASSERT(SSai_api_work.run_to_completion(search), "The silicon search must finish.")
	TEST_ASSERT_EQUAL(search.total_found, 0, "A human must not be found by kind silicon.")
	var/datum/ai_api_work/entity_search/test_view/hidden = make_search(AI_API_SEARCH_KIND_HUMAN, names = ai_api_search_terms("alpha"))
	hidden.shown = FALSE
	TEST_ASSERT(SSai_api_work.run_to_completion(hidden), "The hidden search must finish.")
	TEST_ASSERT_EQUAL(hidden.total_found, 0, "Someone the cameras do not show must not be found.")

/// Checks that machines are found by name where the cameras show them and not where they do not.
/datum/unit_test/ai_api_entity_search/machine

/datum/unit_test/ai_api_entity_search/machine/Run()
	. = ..()
	var/obj/machinery/computer/station_alert/console = allocate(/obj/machinery/computer/station_alert, run_loc_floor_bottom_left)
	var/datum/ai_api_work/entity_search/test_view/search = make_search(AI_API_SEARCH_KIND_MACHINE, names = ai_api_search_terms(console.name))
	TEST_ASSERT(SSai_api_work.run_to_completion(search), "The machine search must finish.")
	TEST_ASSERT(console in search.matches, "A machine in view must be found by name.")
	search = make_search(AI_API_SEARCH_KIND_MACHINE, names = ai_api_search_terms(console.name))
	search.shown = FALSE
	TEST_ASSERT(SSai_api_work.run_to_completion(search), "The hidden machine search must finish.")
	TEST_ASSERT(!(console in search.matches), "A machine out of camera view must not be found.")
	TEST_ASSERT(istext(tool.read_arguments(list("kind" = AI_API_SEARCH_KIND_MACHINE))), "A machine search with nothing to narrow it must be refused.")
	TEST_ASSERT(islist(tool.read_arguments(list("kind" = AI_API_SEARCH_KIND_MACHINE, "machine_type" = "door"))), "A machine search by machine_type must be accepted.")

/// Checks that nothing in a bag, a locker or on a turf with no camera is found.
/datum/unit_test/ai_api_entity_search/hidden_things

/datum/unit_test/ai_api_entity_search/hidden_things/Run()
	. = ..()
	var/obj/item/storage/backpack/pack = allocate(/obj/item/storage/backpack, run_loc_floor_bottom_left)
	var/obj/item/pen/pen = allocate(/obj/item/pen, pack)
	var/obj/structure/closet/locker = allocate(/obj/structure/closet, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/hider = allocate(/mob/living/carbon/human/consistent, locker)
	var/datum/ai_api_work/entity_search/search = make_search_of(list(pen, hider))
	TEST_ASSERT(SSai_api_work.run_to_completion(search), "The search must finish.")
	TEST_ASSERT_EQUAL(search.total_found, 0, "An item in a backpack and a mob in a locker must not be found, even where the cameras show.")
	var/mob/living/carbon/human/open = make_person("Open Person")
	search = make_search_of(list(open))
	TEST_ASSERT(SSai_api_work.run_to_completion(search), "The search must finish.")
	TEST_ASSERT_EQUAL(search.total_found, 1, "A person on a shown turf must be found.")
	var/datum/ai_api_work/entity_search/unseen = make_search_of(list(open), /datum/ai_api_work/entity_search/test_level)
	TEST_ASSERT(SSai_api_work.run_to_completion(unseen), "The search must finish.")
	TEST_ASSERT_EQUAL(unseen.total_found, 0, "A turf no camera shows must find nothing.")

/// Checks the corpse kind keeps only the dead, and that an implant stands for the person who carries it.
/datum/unit_test/ai_api_entity_search/new_kinds

/datum/unit_test/ai_api_entity_search/new_kinds/Run()
	. = ..()
	var/mob/living/carbon/human/dead_person = make_person("Dead Person")
	var/mob/living/carbon/human/live_person = make_person("Live Person")
	dead_person.stat = DEAD
	var/datum/ai_api_work/entity_search/search = make_search(AI_API_SEARCH_KIND_CORPSE)
	search.candidates = list(dead_person, live_person)
	TEST_ASSERT(SSai_api_work.run_to_completion(search), "The corpse search must finish.")
	TEST_ASSERT(length(search.matches) == 1 && (dead_person in search.matches), "Only the dead body must be a corpse.")
	var/obj/item/implant/tracking/implant = allocate(/obj/item/implant/tracking)
	implant.imp_in = live_person
	TEST_ASSERT_EQUAL(ai_api_search_resolve(implant), live_person, "An implant must stand for its carrier.")
	implant.imp_in = null // It was never implanted, so deleting it must not try to remove it from a carrier.
	for(var/kind in AI_API_SEARCH_KINDS)
		TEST_ASSERT(islist(ai_api_search_source(kind)), "Every listed kind must have a source list, missing for [kind].")

/// Checks that a result over the cap is cut off but counted, that the job ends in a bounded loop, and that it tells the brain.
/datum/unit_test/ai_api_entity_search/cap

/datum/unit_test/ai_api_entity_search/cap/Run()
	. = ..()
	for(var/i in 1 to AI_API_SEARCH_TEST_CROWD)
		make_person("Crowd Member [i]")
	var/datum/ai_api_work/entity_search/search = make_search(AI_API_SEARCH_KIND_HUMAN, names = ai_api_search_terms("crowd member"))
	search.step_budget = 2
	TEST_ASSERT(SSai_api_work.run_to_completion(search), "A search in small steps must still finish within the step limit.")
	TEST_ASSERT_EQUAL(length(search.matches), AI_API_SEARCH_MAX_RESULTS, "The results must be cut off at the cap.")
	TEST_ASSERT_EQUAL(search.total_found, AI_API_SEARCH_TEST_CROWD, "Hits past the cap must still be counted.")
	TEST_ASSERT(length(brain.events), "The finished search must tell the brain that asked.")

/// Checks that the world, unknown kinds and an empty search are refused with a usable error.
/datum/unit_test/ai_api_entity_search/rejects

/datum/unit_test/ai_api_entity_search/rejects/Run()
	. = ..()
	for(var/bad_kind in list("world", "zzz no such kind", "/mob/living"))
		var/problem = tool.read_arguments(list("kind" = bad_kind))
		TEST_ASSERT(istext(problem) && findtext(problem, "kind must be one of"), "The kind [bad_kind] must be refused with the list of kinds, got: [problem]")
	TEST_ASSERT(istext(tool.read_arguments(list())), "A search with no argument must be refused.")
	TEST_ASSERT(istext(tool.read_arguments(list("kind" = AI_API_SEARCH_KIND_MECH, "equipment" = "syndicate"))), "Equipment on a mech search must be refused.")
	TEST_ASSERT(islist(tool.read_arguments(list("equipment" = "syndicate|blood-red"))), "A good equipment search must be accepted.")
	TEST_ASSERT_NULL(ai_api_search_source("world"), "No list may exist for the world.")

/// Checks that camera_track takes a handle, and refuses one that is gone.
/datum/unit_test/ai_api_entity_search/track_handle

/datum/unit_test/ai_api_entity_search/track_handle/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/camera_track/track = allocate(/datum/ai_api_tool/awareness/camera_track)
	var/mob/living/carbon/human/person = make_person("Handled Person")
	var/handle = ai_api_handle_table_of(ai)?.issue(person)
	TEST_ASSERT(handle, "The brain must be able to issue a handle.")
	var/result = track.resolve_target(ai, list(), handle)
	TEST_ASSERT(istext(result) && !findtext(result, "Nobody trackable"), "A handle must go through the handle path, not the name path, got: [result]")
	result = track.resolve_target(ai, list("Handled Person" = person), handle)
	TEST_ASSERT_EQUAL(result, person, "A trackable creature must resolve by its handle.")
	result = track.resolve_target(ai, list(), "#999999")
	TEST_ASSERT(istext(result) && findtext(result, "gone"), "A handle never issued must say it is gone, got: [result]")

#undef AI_API_SEARCH_TEST_CROWD
