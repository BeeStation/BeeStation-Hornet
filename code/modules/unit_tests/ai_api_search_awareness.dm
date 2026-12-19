/// A name no real thing has, so an empty search stays empty wherever the test room is.
#define AI_API_SEARCH_TEST_NOTHING "zzqxv nothing"

/// ask_ai with a search sends the AI an event that says to run camera_search and answer on Binary.
/datum/unit_test/ai_api_jobs_base/ask_ai_search

/datum/unit_test/ai_api_jobs_base/ask_ai_search/Run()
	. = ..()
	var/datum/ai_api_tool/ask_ai/tool = allocate(/datum/ai_api_tool/ask_ai)
	var/datum/ai_api_tool_result/result = tool.execute(cyborg_brain, list("search" = "full nitrogen canister", "kind" = AI_API_SEARCH_KIND_MACHINE))
	TEST_ASSERT(!result.is_error, "ask_ai search failed: [result.text]")
	var/list/asks = events_of(ai_brain, AI_API_EVENT_ASK_AI)
	TEST_ASSERT_EQUAL(length(asks), 1, "The AI gets one ask event.")
	var/datum/ai_api_event/ask_event = asks[1]
	TEST_ASSERT(findtext(ask_event.text, "camera_search") && findtext(ask_event.text, "Binary") && findtext(ask_event.text, "nitrogen canister"), "The event says what to find, to run camera_search and to answer on Binary: [ask_event.text]")
	TEST_ASSERT(tool.execute(cyborg_brain, list("kind" = AI_API_SEARCH_KIND_MACHINE)).is_error, "A kind alone, with no search or reason, is refused.")

/// An empty cyborg_search ends with the ask-your-AI hint, and the hint turns firm on repeats.
/datum/unit_test/ai_api_jobs_base/empty_search_hint

/datum/unit_test/ai_api_jobs_base/empty_search_hint/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/sight/search_view/cyborg/tool = allocate(/datum/ai_api_tool/awareness/sight/search_view/cyborg)
	var/list/query = list("query" = AI_API_SEARCH_TEST_NOTHING)
	var/datum/ai_api_tool_result/result = tool.execute(cyborg_brain, query)
	TEST_ASSERT(!result.is_error && findtext(result.text, AI_API_SEARCH_ASK_AI_HINT), "An empty search must end with the hint: [result.text]")
	result = tool.execute(cyborg_brain, query)
	TEST_ASSERT(!findtext(result.text, AI_API_SEARCH_ASK_AI_FIRM_HINT), "The second empty search is still the plain hint.")
	result = tool.execute(cyborg_brain, query)
	TEST_ASSERT(findtext(result.text, AI_API_SEARCH_ASK_AI_FIRM_HINT), "The third empty search for the same thing must be firm: [result.text]")

/// camera_search finds a canister by machine_type and name, and shows its pressure.
/datum/unit_test/ai_api_entity_search/canister

/datum/unit_test/ai_api_entity_search/canister/Run()
	. = ..()
	var/obj/machinery/portable_atmospherics/canister/can = allocate(/obj/machinery/portable_atmospherics/canister, run_loc_floor_bottom_left)
	TEST_ASSERT(islist(tool.read_arguments(list("kind" = AI_API_SEARCH_KIND_MACHINE, "machine_type" = "canister"))), "A machine search by machine_type canister must be accepted.")
	var/datum/ai_api_work/entity_search/test_view/search = allocate(/datum/ai_api_work/entity_search/test_view)
	TEST_ASSERT(search.setup(brain, tool, ai, AI_API_SEARCH_KIND_MACHINE, list(), list(), list(), "test", "canister"), "setup must accept the canister machine type.")
	TEST_ASSERT(SSai_api_work.run_to_completion(search), "The canister search must finish.")
	TEST_ASSERT(can in search.matches, "A canister in camera view must be found.")
	TEST_ASSERT(findtext(tool.describe_hit(ai, can, AI_API_SEARCH_KIND_MACHINE), "kPa"), "A canister hit must show its pressure.")

#undef AI_API_SEARCH_TEST_NOTHING
