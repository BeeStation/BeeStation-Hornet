/// Returns the names of the tools whose definition is declared with defer_loading.
/proc/ai_api_test_deferred_names(datum/ai_api_brain/brain)
	var/list/names = list()
	for(var/list/definition as anything in brain.tool_definitions)
		if(definition["defer_loading"])
			names += definition["name"]
	return names

/// Checks that a lawful AI has the malf tools deferred and not offered, and a malf AI is offered them in a system message while the tools array stays identical.
/datum/unit_test/ai_api_tool_sets_malf

/datum/unit_test/ai_api_tool_sets_malf/Run()
	if(!length(AI_API_INLINE_TOOL_MODELS))
		return // Deferral is off for every model, and build_tools() turns it off again, so there is nothing deferred to check.
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.attach(ai)
	brain.defer_tools = TRUE
	brain.build_tools()
	TEST_ASSERT(length(ai_api_test_deferred_names(brain)), "The malf tools must be declared deferred.")
	TEST_ASSERT(!length(brain.active_tool_names), "A lawful AI must be offered no malf tool.")
	brain.history = list(list("role" = "user", "content" = "hello"))
	brain.offer_tools()
	TEST_ASSERT_EQUAL(length(brain.history), 1, "A lawful AI must get no tool offer message.")
	var/before = json_encode(brain.tool_definitions)
	var/datum/ai_api_tool_result/refused = brain.run_tool(list("id" = "x", "name" = "malf_status", "input" = list()))
	TEST_ASSERT(refused.is_error && findtext(refused.text, "not offered"), "A deferred tool that was not offered must be refused clearly: [refused.text]")
	ai_api_test_make_malf(ai)
	brain.refresh_tools()
	TEST_ASSERT(length(brain.active_tool_names), "A malf AI must have the malf tools.")
	brain.offer_tools()
	TEST_ASSERT_EQUAL(length(brain.history), 2, "Becoming malf must add one system message.")
	var/list/offer = brain.history[2]
	TEST_ASSERT_EQUAL(offer["role"], "system", "The offer must be a system message.")
	var/list/first_block = offer["content"][1]
	TEST_ASSERT_EQUAL(first_block["type"], "tool_addition", "The offer must add tools.")
	TEST_ASSERT_EQUAL(json_encode(brain.tool_definitions), before, "The tools array must not change when the role does.")
	var/length_before = length(brain.history)
	brain.offer_tools()
	TEST_ASSERT_EQUAL(length(brain.history), length_before, "The same offer must not be sent twice.")

/// Checks that a Default cyborg has a minimal set and an engineering cyborg is offered building tools.
/datum/unit_test/ai_api_tool_sets_cyborg

/datum/unit_test/ai_api_tool_sets_cyborg/Run()
	if(!length(AI_API_INLINE_TOOL_MODELS))
		return // Deferral is off for every model, and build_tools() turns it off again, so there is nothing deferred to check.
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg/brain = allocate(/datum/ai_api_brain/cyborg)
	brain.attach(borg)
	TEST_ASSERT(brain.tools_by_name["cyborg_choose_model"], "The catalogue must hold cyborg_choose_model.")
	brain.defer_tools = TRUE
	brain.build_tools()
	TEST_ASSERT(brain.is_tool_available("cyborg_choose_model"), "A Default cyborg must be offered cyborg_choose_model.")
	TEST_ASSERT(!brain.is_tool_available("cyborg_build"), "A Default cyborg must not be offered cyborg_build.")
	TEST_ASSERT(!brain.is_tool_available("cyborg_use_tool_on"), "A Default cyborg must not be offered the work tools.")
	borg.model.transform_to(/obj/item/robot_model/engineering)
	sleep(5 SECONDS)
	brain.refresh_tools()
	TEST_ASSERT(brain.is_tool_available("cyborg_build"), "An engineering cyborg must be offered cyborg_build.")
	TEST_ASSERT(brain.is_tool_available("cyborg_use_tool_on"), "An engineering cyborg must be offered the work tools.")
	TEST_ASSERT(!brain.is_tool_available("cyborg_choose_model"), "A cyborg with a model must not be offered cyborg_choose_model.")
	TEST_ASSERT(!brain.is_tool_available("cyborg_start_surgery"), "An engineering cyborg has no surgery tool.")

/// Checks that rebuilding the tools with no role change gives byte-identical definitions.
/datum/unit_test/ai_api_tool_sets_stable

/datum/unit_test/ai_api_tool_sets_stable/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.attach(ai)
	var/first = json_encode(brain.tool_definitions)
	brain.build_tools()
	TEST_ASSERT_EQUAL(json_encode(brain.tool_definitions), first, "Two builds with the same role must give the same tools.")
	TEST_ASSERT(brain.get_tools_payload_length() > brain.get_tools_payload_length(TRUE) - 1, "The payload length must count every tool.")

/// Checks that a compacted tool called with no arguments returns its parameters and changes nothing.
/datum/unit_test/ai_api_tool_sets_compact

/datum/unit_test/ai_api_tool_sets_compact/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.attach(ai)
	var/datum/ai_api_tool/tool = brain.tools_by_name["search_game_data"]
	var/list/definition = tool.get_definition()
	TEST_ASSERT(length(definition["description"]) < length(tool.description), "search_game_data must be compacted.")
	var/list/properties = definition["input_schema"]["properties"]
	for(var/property_name in properties)
		TEST_ASSERT(!properties[property_name]["description"], "A compacted tool sends no parameter notes.")
	var/datum/ai_api_tool_result/result = tool.execute(brain, list())
	tool.add_usage_to_error(result)
	TEST_ASSERT(result.is_error, "An empty call must be an error.")
	TEST_ASSERT(findtext(result.text, "Usage:") && findtext(result.text, "query"), "The error must give the full usage: [result.text]")

/// Checks that more_tools offers a group once: it joins the active tools, a system message offers it, and an unknown group is refused.
/datum/unit_test/ai_api_tool_sets_more_tools

/datum/unit_test/ai_api_tool_sets_more_tools/Run()
	if(!length(AI_API_INLINE_TOOL_MODELS))
		return // Deferral is off for every model, and build_tools() turns it off again, so there is nothing deferred to check.
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.attach(ai)
	var/datum/ai_api_tool/more_tools/tool = brain.tools_by_name["more_tools"]
	TEST_ASSERT_NOTNULL(tool, "The AI must have more_tools.")
	TEST_ASSERT(tool.execute(brain, list("group" = "no such group")).is_error, "An unknown group must be refused.")
	TEST_ASSERT(!brain.defer_tools && tool.execute(brain, list("group" = AI_API_TOOL_GROUP_SURVEILLANCE)).text == "All your tools are already available.", "With deferral off, more_tools must say every tool is available.")
	brain.defer_tools = TRUE
	brain.build_tools()
	TEST_ASSERT(!brain.is_tool_available("take_photo"), "take_photo must not be offered before its group is.")
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("group" = AI_API_TOOL_GROUP_SURVEILLANCE))
	TEST_ASSERT(!result.is_error && findtext(result.text, "take_photo"), "Offering a group must list its tools: [result.text]")
	TEST_ASSERT(brain.is_tool_available("take_photo"), "take_photo must be offered after its group is.")
	brain.history = list(list("role" = "user", "content" = "hello"))
	brain.offer_tools()
	TEST_ASSERT_EQUAL(length(brain.history), 2, "Offering a group must add one system message.")
