/// A real item that exists in every build.
#define AI_API_REFERENCE_TEST_ITEM_PATH "/obj/item/crowbar"
/// A real item under an excluded path fragment (/badmin), so it must stay out of the index.
#define AI_API_REFERENCE_TEST_EXCLUDED_PATH "/obj/item/bombcore/badmin"

/// Checks that the game reference tools find real types, refuse unknown ones and respect their caps.
/datum/unit_test/ai_api_reference

/datum/unit_test/ai_api_reference/Run()
	var/datum/ai_api_tool/game_reference/search_game_data/search_tool = allocate(/datum/ai_api_tool/game_reference/search_game_data)
	var/datum/ai_api_tool/game_reference/get_game_data/get_tool = allocate(/datum/ai_api_tool/game_reference/get_game_data)
	var/datum/ai_api_tool/game_reference/list_subtypes/subtypes_tool = allocate(/datum/ai_api_tool/game_reference/list_subtypes)

	var/datum/ai_api_tool_result/found = search_tool.execute(null, list("query" = "crowbar", "category" = AI_API_GAME_CATEGORY_ITEM))
	TEST_ASSERT(!found.is_error, "Searching for crowbar failed: [found.text]")
	TEST_ASSERT(findtext(found.text, AI_API_REFERENCE_TEST_ITEM_PATH), "Searching for crowbar did not return [AI_API_REFERENCE_TEST_ITEM_PATH]: [found.text]")

	var/datum/ai_api_tool_result/details = get_tool.execute(null, list("typepath" = AI_API_REFERENCE_TEST_ITEM_PATH))
	TEST_ASSERT(!details.is_error, "get_game_data rejected a real item: [details.text]")
	TEST_ASSERT(findtext(details.text, "Force"), "get_game_data for a crowbar had no force: [details.text]")

	TEST_ASSERT(get_tool.execute(null, list("typepath" = "/obj/item/this_type_does_not_exist")).is_error, "get_game_data accepted a path that is not in the index.")
	TEST_ASSERT(get_tool.execute(null, list("typepath" = "/mob/living/carbon/human/../../../datum")).is_error, "get_game_data accepted a malformed path.")
	TEST_ASSERT(get_tool.execute(null, list("typepath" = AI_API_REFERENCE_TEST_EXCLUDED_PATH)).is_error, "get_game_data accepted a real path from an excluded admin category.")

	var/datum/ai_api_tool_result/everything = search_tool.execute(null, list("query" = "/obj", "limit" = 100000))
	TEST_ASSERT(!everything.is_error, "A broad search failed: [everything.text]")
	TEST_ASSERT(length(splittext(everything.text, "\n")) <= AI_API_GAME_MAX_SEARCH_LIMIT, "A search returned more than the result cap.")

	var/datum/ai_api_tool_result/children = subtypes_tool.execute(null, list("typepath" = "/obj/item", "limit" = 100000))
	TEST_ASSERT(!children.is_error, "list_subtypes failed on a category root: [children.text]")
	TEST_ASSERT(length(splittext(children.text, "\n")) <= AI_API_GAME_MAX_SUBTYPE_LIMIT + 1, "list_subtypes returned more than the result cap.")

#undef AI_API_REFERENCE_TEST_ITEM_PATH
#undef AI_API_REFERENCE_TEST_EXCLUDED_PATH
