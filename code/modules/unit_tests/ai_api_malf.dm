/// Text of the objective given to the test malf AI.
#define AI_API_TEST_OBJECTIVE_TEXT "Test objective: keep the lights on."

/// Gives an AI the malf antagonist datum with a single known objective and returns the datum.
/proc/ai_api_test_make_malf(mob/living/silicon/ai/ai)
	ai.mind_initialize()
	var/datum/antagonist/malf_ai/malf = new /datum/antagonist/malf_ai(FALSE)
	ai.mind.add_antag_datum(malf)
	var/datum/objective/objective = new /datum/objective
	objective.explanation_text = AI_API_TEST_OBJECTIVE_TEXT
	malf.add_objective(objective)
	return malf

/// Checks that every malf tool refuses an AI that is not a malfunctioning AI.
/datum/unit_test/ai_api_malf_not_malf

/datum/unit_test/ai_api_malf_not_malf/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	for(var/tool_type in typesof(/datum/ai_api_tool/malf) - /datum/ai_api_tool/malf)
		var/datum/ai_api_tool/tool = allocate(tool_type)
		var/datum/ai_api_tool_result/result = tool.execute(brain, list("name" = "anything", "area_name" = "anything"))
		TEST_ASSERT(result.is_error, "[tool.name] must refuse an AI that is not malfunctioning.")
		TEST_ASSERT_EQUAL(result.text, AI_API_MALF_NOT_MALF_ERROR, "[tool.name] must say that the AI is not malfunctioning.")
	TEST_ASSERT_EQUAL(ai_api_get_antag_context(ai), "", "An AI with no antagonist role must get an empty antagonist context.")

/// Checks that the antagonist context lists the objectives of a malf AI.
/datum/unit_test/ai_api_malf_context

/datum/unit_test/ai_api_malf_context/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	ai_api_test_make_malf(ai)
	var/context = ai_api_get_antag_context(ai)
	TEST_ASSERT(findtext(context, AI_API_TEST_OBJECTIVE_TEXT), "The antagonist context must list the objectives.")
	TEST_ASSERT(findtext(context, "Processing power"), "The antagonist context must show the processing power of a malf AI.")

/// Checks that buying a module that costs too much fails and spends nothing.
/datum/unit_test/ai_api_malf_unaffordable

/datum/unit_test/ai_api_malf_unaffordable/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	ai_api_test_make_malf(ai)
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	ai.malf_picker.processing_time = 0
	var/datum/ai_api_tool/malf/buy_module/tool = allocate(/datum/ai_api_tool/malf/buy_module)
	var/datum/ai_module/module = pick(ai_api_get_buyable_modules(ai.malf_picker))
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("name" = module.name))
	TEST_ASSERT(result.is_error, "Buying [module.name] with no processing power must fail.")
	TEST_ASSERT_EQUAL(ai.malf_picker.processing_time, 0, "A failed purchase must not change the processing power.")
	TEST_ASSERT_EQUAL(length(ai.current_modules), 0, "A failed purchase must not grant a module.")

/// Checks that area names match case-insensitively (exact first, then a unique partial) and that the suggestions list real names.
/datum/unit_test/ai_api_malf_apc_name_match

/datum/unit_test/ai_api_malf_apc_name_match/Run()
	var/list/names = list("Engineering", "Engineering - Storage", "Chief Engineer's Office")
	TEST_ASSERT_EQUAL(ai_api_match_name(names, "engineering"), 1, "An exact name must win over a longer name that contains it.")
	TEST_ASSERT_EQUAL(ai_api_match_name(names, "chief engineer"), 3, "A unique partial name must match.")
	TEST_ASSERT_EQUAL(ai_api_match_name(names, "Hallway"), 0, "A name that matches nothing must not match.")
	TEST_ASSERT(findtext(ai_api_name_suggestions(names), "Engineering - Storage"), "The suggestions must list real area names.")

#undef AI_API_TEST_OBJECTIVE_TEXT
