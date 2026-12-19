/// Part of the result text run_tool gives when a tool runtimed. No tool may ever produce it.
#define AI_API_TOOL_RUN_BUG_TEXT "because of a bug in the game"
/// Length of the text sent as an oversized argument.
#define AI_API_TOOL_RUN_OVERSIZED_LENGTH 5000
/// Number of kinds of malformed input make_wrong_input can build.
#define AI_API_TOOL_RUN_WRONG_VARIANTS 5
/// Most model items tried as the target of every tool; the rest add time and no new code paths.
#define AI_API_TOOL_RUN_MAX_MODULE_SAMPLES 3
/// A number far outside every range a tool allows.
#define AI_API_TOOL_RUN_HUGE_NUMBER 99999999

/**
 * Runs every tool of the cyborg brain through the brain's run_tool, like a model's tool call would, and checks that
 * none of them runtimes whatever the input. Subtypes choose the state of the cyborg.
 */
/datum/unit_test/ai_api_tool_runs_cyborg
	abstract_type = /datum/unit_test/ai_api_tool_runs_cyborg
	/// The cyborg the brain plays.
	var/mob/living/silicon/robot/robot
	/// The brain that plays it, attached through its real attach proc.
	var/datum/ai_api_brain/cyborg/brain
	/// Somebody for the tools to target.
	var/mob/living/carbon/human/bystander
	/// Things the tools can be pointed at.
	var/obj/machinery/door/airlock/airlock
	var/obj/machinery/recharger/recharger
	var/obj/machinery/recharge_station/station
	var/obj/effect/decal/cleanable/dirt/dirt
	/// Names tried as the target of every tool.
	var/list/sample_names = list()
	/// Tools that start a task, as the model sees their names.
	var/static/list/task_tool_names = list(
		"cyborg_move_to",
		"cyborg_follow",
		"cyborg_use_tool_on",
		"cyborg_use_on_all",
		"cyborg_pull",
		"cyborg_flee",
		"cyborg_recharge",
		"cyborg_engage",
		"cyborg_fire_at",
	)
	/// Arguments that take free text, whatever the tool.
	var/static/list/free_text_keys = list("message", "note", "question")
	/// Tools that really wait in game time, as the model sees their names.
	var/static/list/slow_tool_names = list("cyborg_wait")
	/// TRUE if the slow tools run with valid input; only one variant needs to, the others run them with the quick kinds of input.
	var/run_slow_tools = FALSE
	/// TRUE if the cyborg cannot act, so every task tool must refuse valid input.
	var/expect_refusal = FALSE
	/// Text longer than any argument may be, built once because every tool and variant sends it.
	var/static/oversized_text

/datum/unit_test/ai_api_tool_runs_cyborg/Run()
	robot = create_robot()
	TEST_ASSERT(!QDELETED(robot), "The test cyborg deleted itself while initialising.")
	build_scene()
	brain = allocate(/datum/ai_api_brain/cyborg)
	brain.attach(robot)
	TEST_ASSERT(brain.is_attached(), "The brain must attach to the cyborg.")
	brain.deferred_tool_names = list() // Offer every tool, so the deferred ones are run too.
	TEST_ASSERT_EQUAL(length(brain.tools_by_name), length(brain.get_tool_types()), "Every tool of the brain must have a unique name.")
	apply_state()
	run_every_tool()

/datum/unit_test/ai_api_tool_runs_cyborg/Destroy()
	if(brain?.pawn)
		brain.detach("test finished")
	return ..()

/// Returns the cyborg to test. Subtypes change what it holds.
/datum/unit_test/ai_api_tool_runs_cyborg/proc/create_robot()
	return allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)

/// Puts the cyborg in the state the subtype tests, after the brain is attached.
/datum/unit_test/ai_api_tool_runs_cyborg/proc/apply_state()
	return

/// Puts things next to the cyborg and lists their names as targets.
/datum/unit_test/ai_api_tool_runs_cyborg/proc/build_scene()
	var/turf/east = get_step(robot, EAST)
	var/turf/north = get_step(robot, NORTH)
	var/turf/north_east = get_step(robot, NORTHEAST)
	TEST_ASSERT(east && north && north_east, "The cyborg needs open floor around it.")
	airlock = allocate(/obj/machinery/door/airlock, east)
	station = allocate(/obj/machinery/recharge_station, north)
	recharger = allocate(/obj/machinery/recharger, north_east)
	bystander = allocate(/mob/living/carbon/human/consistent, get_turf(robot))
	bystander.name = "Testy Bystander"
	bystander.real_name = "Testy Bystander"
	dirt = allocate(/obj/effect/decal/cleanable/dirt, get_turf(robot))
	var/area/robot_area = get_area(robot)
	sample_names = list(airlock.name, station.name, recharger.name, bystander.name, dirt.name, AI_API_BORG_DEST_AI_EYE, robot_area.name, "zzzz no such thing")
	var/module_samples = 0
	for(var/obj/item/module_item in robot.model?.modules)
		if(module_samples++ >= AI_API_TOOL_RUN_MAX_MODULE_SAMPLES)
			break
		sample_names += module_item.name

/// Runs every tool with empty, wrong and plausible input.
/datum/unit_test/ai_api_tool_runs_cyborg/proc/run_every_tool()
	for(var/tool_name in brain.tools_by_name)
		var/datum/ai_api_tool/tool = brain.tools_by_name[tool_name]
		run_one(tool_name, list(), "empty input", FALSE)
		for(var/variant in 1 to AI_API_TOOL_RUN_WRONG_VARIANTS)
			run_one(tool_name, make_wrong_input(tool, variant), "wrong input kind [variant]", FALSE)
		if(!run_slow_tools && (tool_name in slow_tool_names))
			continue
		var/list/tried_inputs = list()
		for(var/sample_name in sample_names)
			var/list/valid_input = make_valid_input(tool, sample_name)
			var/encoded_input = json_encode(valid_input)
			if(encoded_input in tried_inputs) // A tool with no name argument gets the same input for every sample: once is enough (cyborg_wait sleeps for real).
				continue
			tried_inputs += encoded_input
			run_one(tool_name, valid_input, "valid input aimed at [sample_name]", expect_refusal)
		cleanup_tasks()

/**
 * Runs one tool call through run_tool and checks the result.
 *
 * Arguments:
 * * tool_name - The tool to call.
 * * input - What the model sent.
 * * label - Describes the input in failure messages.
 * * must_refuse - TRUE if a task tool has to give an error for this input.
 */
/datum/unit_test/ai_api_tool_runs_cyborg/proc/run_one(tool_name, list/input, label, must_refuse)
	var/list/block = list("type" = "tool_use", "id" = "test", "name" = tool_name, "input" = input)
	brain.events.Cut()
	var/datum/ai_api_tool_result/result = brain.run_tool(block)
	TEST_ASSERT_NOTNULL(result, "[tool_name] gave no result with [label].")
	TEST_ASSERT(length(result.text), "[tool_name] gave an empty result with [label].")
	TEST_ASSERT(!findtext(result.text, AI_API_TOOL_RUN_BUG_TEXT), "[tool_name] runtimed with [label]: [json_encode(input)]")
	if(!(tool_name in task_tool_names))
		return
	if(must_refuse)
		TEST_ASSERT(result.is_error, "[tool_name] must refuse with [label] when the cyborg cannot act, but said: [result.text]")
		return
	ai_api_test_finish_queued_plans() // A move tool queues its route search: let it finish, as the work subsystem would, so the walk has started.
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(robot)
	if(!result.is_error && !findtext(result.text, "already", 1, 0))
		TEST_ASSERT(controller?.task_kind || told_failure_of_queued_search(result), "[tool_name] reported success with [label] but started no task: [result.text]")
	cleanup_tasks()

/// Returns TRUE if the tool only queued a search and the search then ended without a walk, with an event that tells the cyborg why (a refusal the model can read).
/datum/unit_test/ai_api_tool_runs_cyborg/proc/told_failure_of_queued_search(datum/ai_api_tool_result/result)
	if(!findtext(result.text, "queued"))
		return FALSE
	for(var/datum/ai_api_event/event as anything in brain.events)
		if(event.kind == AI_API_EVENT_TOOL_DONE && length(event.text))
			return TRUE
	return FALSE

/// Stops any task and lets go of anything the cyborg pulls.
/datum/unit_test/ai_api_tool_runs_cyborg/proc/cleanup_tasks()
	ai_api_get_cyborg_controller(robot)?.stop_task()
	ai_api_cyborg_cancel_plans(robot)
	robot.stop_pulling()

/// Returns input that has the right shape and aims every name argument at sample_name.
/datum/unit_test/ai_api_tool_runs_cyborg/proc/make_valid_input(datum/ai_api_tool/tool, sample_name)
	var/list/input = list()
	var/list/properties = tool.input_schema["properties"]
	for(var/key in properties)
		var/list/property = properties[key]
		var/list/options = property["enum"]
		if(length(options))
			input[key] = options[1]
		else if(property["type"] == "number")
			input[key] = property["minimum"]
		else if(key in free_text_keys)
			input[key] = "Hello there"
		else if(key == "channel")
			input[key] = "Common"
		else
			input[key] = sample_name
	return input

/// Returns input whose arguments are all wrong in one way. The kinds are numbered 1 to AI_API_TOOL_RUN_WRONG_VARIANTS.
/datum/unit_test/ai_api_tool_runs_cyborg/proc/make_wrong_input(datum/ai_api_tool/tool, variant)
	var/list/input = list("bogus" = list())
	var/list/properties = tool.input_schema["properties"]
	for(var/key in properties)
		var/list/property = properties[key]
		input[key] = make_wrong_value(property["type"] == "number", variant)
	return input

/// Returns one wrong argument value. is_number tells which type the schema asks for.
/datum/unit_test/ai_api_tool_runs_cyborg/proc/make_wrong_value(is_number, variant)
	switch(variant)
		if(1)
			return is_number ? "abc" : list("x")
		if(2)
			return is_number ? list(1) : 42
		if(3)
			return is_number ? AI_API_TOOL_RUN_HUGE_NUMBER : make_oversized_text()
		if(4)
			return is_number ? -1 : ""
	return null

/// Returns text longer than any argument may be.
/datum/unit_test/ai_api_tool_runs_cyborg/proc/make_oversized_text()
	if(oversized_text)
		return oversized_text
	for(var/i in 1 to AI_API_TOOL_RUN_OVERSIZED_LENGTH)
		oversized_text += "a"
	return oversized_text

/// Runs the tools on a cyborg with no model, so it holds no item.
/datum/unit_test/ai_api_tool_runs_cyborg/no_item

/datum/unit_test/ai_api_tool_runs_cyborg/no_item/apply_state()
	TEST_ASSERT_NULL(robot.module_active, "A cyborg with no model must have no active item.")

/// Runs the tools on an engineering cyborg that has its RCD selected through the real select proc. The only variant that runs the slow tools with valid input.
/datum/unit_test/ai_api_tool_runs_cyborg/active_item
	run_slow_tools = TRUE

/datum/unit_test/ai_api_tool_runs_cyborg/active_item/create_robot()
	return allocate_engineering_borg_with_rcd()

/// Runs the tools on a cyborg that had an item selected and then put it away.
/datum/unit_test/ai_api_tool_runs_cyborg/item_put_away

/datum/unit_test/ai_api_tool_runs_cyborg/item_put_away/create_robot()
	var/mob/living/silicon/robot/borg = allocate_engineering_borg_with_rcd()
	borg.uneq_active()
	TEST_ASSERT_NULL(borg.module_active, "Putting the item away must clear the active item.")
	return borg

#undef AI_API_TOOL_RUN_BUG_TEXT
#undef AI_API_TOOL_RUN_OVERSIZED_LENGTH
#undef AI_API_TOOL_RUN_WRONG_VARIANTS
#undef AI_API_TOOL_RUN_HUGE_NUMBER
#undef AI_API_TOOL_RUN_MAX_MODULE_SAMPLES
