/// Tanks the cap test makes, more than AI_API_AREA_SEARCH_MAX_RESULTS.
#define AI_API_AREA_SEARCH_TEST_TANKS (AI_API_AREA_SEARCH_MAX_RESULTS + 3)

/// An area search whose camera check answers as the test says, since the test map has no cameras.
/datum/ai_api_work/area_search/test_view
	/// What every turf is said to be: shown by the cameras or not.
	var/shown = TRUE

/datum/ai_api_work/area_search/test_view/is_turf_shown(turf/spot)
	return shown

/// Checks area_search over a turf of the test floor: kind, name, containers, the camera check, a bad kind and the cap.
/datum/unit_test/ai_api_area_search

/// Returns a finished search of the kind over the turf, as an AI that sees every tile.
/datum/unit_test/ai_api_area_search/proc/run_search(mob/living/silicon/ai/ai, datum/ai_api_brain/ai/brain, kind, list/names = list(), containers = FALSE, shown = TRUE)
	var/datum/ai_api_work/area_search/test_view/search = allocate(/datum/ai_api_work/area_search/test_view)
	search.shown = shown
	var/datum/ai_api_tool/awareness/area_search/tool = allocate(/datum/ai_api_tool/awareness/area_search)
	TEST_ASSERT(search.setup(brain, tool, ai, kind, names, containers, list(run_loc_floor_bottom_left), "test", TRUE), "setup must accept the kind [kind].")
	TEST_ASSERT(SSai_api_work.run_to_completion(search), "The area search must finish.")
	return search

/datum/unit_test/ai_api_area_search/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	ai.ai_api_brain = brain
	var/turf/floor = run_loc_floor_bottom_left
	var/obj/item/tank/internals/oxygen/floor_tank = allocate(/obj/item/tank/internals/oxygen, floor)
	var/datum/ai_api_work/area_search/search = run_search(ai, brain, AI_API_AREA_SEARCH_KIND_GAS_TANK)
	TEST_ASSERT(floor_tank in search.matches, "A gas tank on the floor must be found.")
	TEST_ASSERT_EQUAL(search.total_found, 1, "Only the one tank is there.")
	TEST_ASSERT_EQUAL(search.turfs_searched, 1, "The one turf must be counted as searched.")
	search = run_search(ai, brain, AI_API_AREA_SEARCH_KIND_TOOL)
	TEST_ASSERT_EQUAL(search.total_found, 0, "A tank must not be found as a tool.")

	var/obj/structure/closet/crate/crate = allocate(/obj/structure/closet/crate, floor)
	var/obj/item/tank/internals/plasma/crate_tank = allocate(/obj/item/tank/internals/plasma, crate)
	search = run_search(ai, brain, AI_API_AREA_SEARCH_KIND_GAS_TANK)
	TEST_ASSERT(!(crate_tank in search.matches), "A tank in a crate must not be found without containers.")
	search = run_search(ai, brain, AI_API_AREA_SEARCH_KIND_GAS_TANK, containers = TRUE)
	TEST_ASSERT(crate_tank in search.matches, "A tank in an unlocked crate must be found with containers.")
	TEST_ASSERT_EQUAL(search.holders[crate_tank], crate, "The hit must say which crate holds it.")
	crate.locked = TRUE
	search = run_search(ai, brain, AI_API_AREA_SEARCH_KIND_GAS_TANK, containers = TRUE)
	TEST_ASSERT(!(crate_tank in search.matches), "A tank in a locked crate must not be found.")
	crate.locked = FALSE

	search = run_search(ai, brain, AI_API_AREA_SEARCH_KIND_GAS_TANK, ai_api_search_terms("PLASMA"), TRUE)
	TEST_ASSERT(crate_tank in search.matches, "The name filter must find the plasma tank, whatever the case.")
	TEST_ASSERT(!(floor_tank in search.matches), "The name filter must leave out the oxygen tank.")

	search = run_search(ai, brain, AI_API_AREA_SEARCH_KIND_GAS_TANK, shown = FALSE)
	TEST_ASSERT_EQUAL(search.total_found, 0, "A turf the cameras do not show must not be searched.")
	TEST_ASSERT_EQUAL(search.turfs_out_of_view, 1, "The unseen turf must be counted.")

	var/datum/ai_api_tool/awareness/area_search/tool = allocate(/datum/ai_api_tool/awareness/area_search)
	var/datum/ai_api_work/area_search/refused = allocate(/datum/ai_api_work/area_search)
	TEST_ASSERT(!refused.setup(brain, tool, ai, "/obj/item/tank", list(), FALSE, list(floor), "test", TRUE), "A typepath is not a kind and must be refused.")
	TEST_ASSERT(istext(tool.read_arguments(ai, list("kind" = "bogus", "area" = "Anywhere"))), "A bad kind must give an error text.")
	TEST_ASSERT(istext(tool.read_arguments(ai, list("area" = "Anywhere"))), "A missing kind must give an error text.")

/// The search lists at most AI_API_AREA_SEARCH_MAX_RESULTS hits and counts the rest.
/datum/unit_test/ai_api_area_search/cap

/datum/unit_test/ai_api_area_search/cap/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	ai.ai_api_brain = brain
	for(var/count in 1 to AI_API_AREA_SEARCH_TEST_TANKS)
		allocate(/obj/item/tank/internals/oxygen, run_loc_floor_bottom_left)
	var/datum/ai_api_work/area_search/search = run_search(ai, brain, AI_API_AREA_SEARCH_KIND_GAS_TANK)
	TEST_ASSERT_EQUAL(length(search.matches), AI_API_AREA_SEARCH_MAX_RESULTS, "The listed hits must stop at the cap.")
	TEST_ASSERT_EQUAL(search.total_found, AI_API_AREA_SEARCH_TEST_TANKS, "Every tank must still be counted.")

#undef AI_API_AREA_SEARCH_TEST_TANKS
