/// Text run_tool() returns when a tool runtimes. No tool may ever produce it.
#define AI_API_TEST_BUG_WORDING "failed because of a bug in the game"
/// Length of the oversized text argument.
#define AI_API_TEST_HUGE_TEXT_LENGTH 5000
/// Number put in text arguments.
#define AI_API_TEST_WRONG_NUMBER 12345
/// Text put in text arguments of a valid call when the schema gives no choices.
#define AI_API_TEST_PLAIN_TEXT "test"

/**
 * Runs every tool of the AI brain through run_tool(), the path the live brain uses, and checks none runtimes.
 *
 * Each tool gets an empty input, wrong typed inputs and one plausible valid input. The valid call is skipped
 * for tools whose success would break the test environment (see get_excluded_valid_calls()).
 */
/datum/unit_test/ai_api_tool_runs_ai
	/// The AI the tools act as.
	var/mob/living/silicon/ai/ai
	/// The brain attached to it.
	var/datum/ai_api_brain/ai/brain
	/// Input values used for every property in the wrong type inputs.
	var/list/wrong_values

/datum/unit_test/ai_api_tool_runs_ai/Run()
	ai = allocate_ai_api_test_ai()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.attach(ai)
	brain.deferred_tool_names = list() // Offer every tool, so the deferred ones are run too.
	TEST_ASSERT(length(brain.tools_by_name), "attach() must build the brain's tools.")
	wrong_values = list(AI_API_TEST_WRONG_NUMBER, -1, list("a", 1), list("key" = "value"), huge_text(), "", TRUE)
	for(var/tool_name in brain.tools_by_name)
		check_tool(tool_name, brain.tools_by_name[tool_name])
	check_unknown_tool()

/datum/unit_test/ai_api_tool_runs_ai/Destroy()
	brain?.detach("the test finished")
	return ..()

/// Runs one tool with every kind of input.
/datum/unit_test/ai_api_tool_runs_ai/proc/check_tool(tool_name, datum/ai_api_tool/tool)
	run_and_check(tool_name, list(), "empty input")
	var/list/keys = get_input_keys(tool)
	for(var/value in wrong_values)
		var/list/input = list()
		for(var/key in keys)
			input[key] = value
		run_and_check(tool_name, input, "every argument set to [copytext(json_encode(list(value)), 1, 80)]")
	if(!(tool_name in get_excluded_valid_calls()))
		run_and_check(tool_name, make_valid_input(tool_name, tool), "a plausible valid input")

/// Runs the tool and checks the result. what describes the input for the failure message.
/datum/unit_test/ai_api_tool_runs_ai/proc/run_and_check(tool_name, list/input, what)
	var/datum/ai_api_tool_result/result = brain.run_tool(list("type" = "tool_use", "id" = "test", "name" = tool_name, "input" = input))
	if(!istype(result))
		Fail("[tool_name] with [what] did not return a /datum/ai_api_tool_result.", __FILE__, __LINE__)
		return
	if(!istext(result.text) || !length(result.text))
		Fail("[tool_name] with [what] returned a result with no text.", __FILE__, __LINE__)
	else if(findtext(result.text, AI_API_TEST_BUG_WORDING))
		Fail("[tool_name] with [what] runtimed (see the runtime log for the line). The AI was told: [result.text]", __FILE__, __LINE__)

/// Unknown names and non text names must also come back as errors, not runtimes.
/datum/unit_test/ai_api_tool_runs_ai/proc/check_unknown_tool()
	for(var/bad_name in list("no_such_tool", "", AI_API_TEST_WRONG_NUMBER, list("x")))
		var/datum/ai_api_tool_result/result = brain.run_tool(list("type" = "tool_use", "id" = "test", "name" = bad_name, "input" = list()))
		TEST_ASSERT(istype(result) && result.is_error && length(result.text), "An unknown tool name must give an error the model can read.")
	var/datum/ai_api_tool_result/result = brain.run_tool(list("type" = "tool_use", "id" = "test", "name" = "look", "input" = "not a list"))
	TEST_ASSERT(istype(result) && length(result.text) && !findtext(result.text, AI_API_TEST_BUG_WORDING), "A tool_use whose input is not an object must not runtime.")

/// Returns every argument name worth filling: the schema's, plus the common ones tools without a schema read.
/datum/unit_test/ai_api_tool_runs_ai/proc/get_input_keys(datum/ai_api_tool/tool)
	var/list/keys = list("command", "path", "name", "target", "query")
	var/list/properties = tool.input_schema?["properties"]
	for(var/key in properties)
		keys |= key
	return keys

/// Returns text far over any argument limit.
/datum/unit_test/ai_api_tool_runs_ai/proc/huge_text()
	var/text = "a"
	while(length(text) < AI_API_TEST_HUGE_TEXT_LENGTH)
		text += text
	return text

/// Builds a valid input from the tool's schema: the first choice, the smallest number, plain text, then applies the overrides.
/datum/unit_test/ai_api_tool_runs_ai/proc/make_valid_input(tool_name, datum/ai_api_tool/tool)
	var/list/input = list()
	var/list/properties = tool.input_schema?["properties"]
	for(var/key in properties)
		var/list/property = properties[key]
		input[key] = make_valid_value(property)
	var/list/overrides = get_valid_overrides(tool_name)
	for(var/key in overrides)
		input[key] = overrides[key]
	return input

/// Returns a valid value for one property schema.
/datum/unit_test/ai_api_tool_runs_ai/proc/make_valid_value(list/property)
	if(property["type"] == "boolean")
		return TRUE
	if(property["type"] == "number")
		return property["minimum"] || 1
	var/list/choices = property["enum"]
	if(length(choices))
		return choices[1]
	var/max_length = property["maxLength"] || length(AI_API_TEST_PLAIN_TEXT)
	return copytext(AI_API_TEST_PLAIN_TEXT, 1, max_length + 1)

/// Returns arguments that must differ from the schema generated ones to be valid.
/datum/unit_test/ai_api_tool_runs_ai/proc/get_valid_overrides(tool_name)
	switch(tool_name)
		if("memory")
			return list("command" = "view", "path" = "/memories")
		if("say_radio", "state_laws")
			return list("channel" = "Common")
		if("camera_goto")
			return list("target" = get_first_camera_tag())
	return list()

/// Returns the id of a camera on the map, or an area name if there is none.
/datum/unit_test/ai_api_tool_runs_ai/proc/get_first_camera_tag()
	for(var/obj/machinery/camera/camera as anything in GLOB.cameranet.cameras)
		if(camera.c_tag)
			return camera.c_tag
	return "Bridge"

/**
 * Tools that only run with empty and wrong typed inputs, because a valid call has effects the test
 * environment cannot take:
 * - announce, call_shuttle and cancel_shuttle change the round (shuttle call, station wide announcement).
 * - request_mentor_help and request_admin_help raise real help tickets and notify admins.
 * - malf_buy_module, malf_use_ability and malf_hack_apc spend malfunction power and act on the station.
 */
/datum/unit_test/ai_api_tool_runs_ai/proc/get_excluded_valid_calls()
	return list(
		"announce", "call_shuttle", "cancel_shuttle",
		"request_mentor_help", "request_admin_help",
		"malf_buy_module", "malf_use_ability", "malf_hack_apc",
	)
