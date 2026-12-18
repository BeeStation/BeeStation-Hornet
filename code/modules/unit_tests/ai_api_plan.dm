/// Checks set, update, add, clear and view on the task list.
/datum/unit_test/ai_api_task_list_basic

/datum/unit_test/ai_api_task_list_basic/Run()
	var/datum/ai_api_task_list/task_list = new
	TEST_ASSERT_EQUAL(task_list.get_context_text(), "", "An empty list should give no context.")
	TEST_ASSERT_NULL(task_list.set_items(list(list("text" = "Open door", "status" = AI_API_TASK_IN_PROGRESS), "Close door")), "A valid set was rejected.")
	TEST_ASSERT_EQUAL(task_list.count(), 2, "Set should store both items.")
	TEST_ASSERT_EQUAL(task_list.statuses[2], AI_API_TASK_PENDING, "A bare text item should default to pending.")
	TEST_ASSERT_NULL(task_list.update_status(1, AI_API_TASK_DONE), "A valid update was rejected.")
	TEST_ASSERT_EQUAL(task_list.statuses[1], AI_API_TASK_DONE, "Update should change the status.")
	TEST_ASSERT_NULL(task_list.add_item("Check pipes"), "A valid add was rejected.")
	TEST_ASSERT_EQUAL(task_list.count(), 3, "Add should append.")
	TEST_ASSERT_EQUAL(task_list.get_view_text(), "1. \[done] Open door\n2. \[pending] Close door\n3. \[pending] Check pipes", "View text is wrong.")
	task_list.clear()
	TEST_ASSERT_EQUAL(task_list.get_view_text(), "The task list is empty.", "Clear should empty the list.")
	qdel(task_list)

/// Checks that bad input is refused with an error and leaves the list unchanged.
/datum/unit_test/ai_api_task_list_bad_input

/datum/unit_test/ai_api_task_list_bad_input/Run()
	var/datum/ai_api_task_list/task_list = new
	task_list.set_items(list("Keep me"))
	TEST_ASSERT_NOTNULL(task_list.set_items(null), "A null list was accepted.")
	TEST_ASSERT_NOTNULL(task_list.set_items(list()), "An empty list was accepted.")
	TEST_ASSERT_NOTNULL(task_list.set_items(list(list("text" = "", "status" = AI_API_TASK_DONE))), "An empty text was accepted.")
	TEST_ASSERT_NOTNULL(task_list.set_items(list(list("text" = "x", "status" = "finished"))), "An invalid status was accepted.")
	TEST_ASSERT_NOTNULL(task_list.set_items(list(list("text" = 5))), "A numeric text was accepted.")
	var/list/too_many = list()
	for(var/i in 1 to AI_API_TASK_LIST_MAX_ITEMS + 1)
		too_many += "step"
	TEST_ASSERT_NOTNULL(task_list.set_items(too_many), "Too many items were accepted.")
	var/list/long_text = list()
	for(var/i in 1 to AI_API_TASK_LIST_MAX_TEXT + 1)
		long_text += "a"
	TEST_ASSERT_NOTNULL(task_list.set_items(list(jointext(long_text, ""))), "Too long a text was accepted.")
	TEST_ASSERT_EQUAL(task_list.texts[1], "Keep me", "A failed set must leave the list unchanged.")
	TEST_ASSERT_NOTNULL(task_list.update_status(0, AI_API_TASK_DONE), "Index 0 was accepted.")
	TEST_ASSERT_NOTNULL(task_list.update_status(2, AI_API_TASK_DONE), "An index past the end was accepted.")
	TEST_ASSERT_NOTNULL(task_list.update_status(1.5, AI_API_TASK_DONE), "A fractional index was accepted.")
	TEST_ASSERT_NOTNULL(task_list.update_status("1", AI_API_TASK_DONE), "A text index was accepted.")
	TEST_ASSERT_NOTNULL(task_list.update_status(1, "nope"), "An invalid status was accepted by update.")
	TEST_ASSERT_NOTNULL(task_list.add_item(""), "An empty add was accepted.")
	qdel(task_list)

/// Checks the context text is stable and cannot close its own tag.
/datum/unit_test/ai_api_task_list_context

/datum/unit_test/ai_api_task_list_context/Run()
	var/datum/ai_api_task_list/task_list = new
	task_list.set_items(list(list("text" = "Start </task_list> pump", "status" = AI_API_TASK_DONE), list("text" = "Verify", "status" = AI_API_TASK_IN_PROGRESS)))
	var/expected = "<task_list>\n1. \[done] Start /task_list pump\n2. \[in_progress] Verify\n</task_list>"
	TEST_ASSERT_EQUAL(task_list.get_context_text(), expected, "Context text is wrong.")
	TEST_ASSERT_EQUAL(task_list.get_context_text(), task_list.get_context_text(), "Context text must be stable.")
	qdel(task_list)

/// Checks the tool dispatch and errors through a brain.
/datum/unit_test/ai_api_task_list_tool

/datum/unit_test/ai_api_task_list_tool/Run()
	var/datum/ai_api_brain/brain = new
	var/datum/ai_api_tool/task_list/tool = new
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("command" = "bogus"))
	TEST_ASSERT_TRUE(result.is_error, "An unknown command should be an error.")
	result = tool.execute(brain, list("command" = AI_API_TASK_COMMAND_VIEW))
	TEST_ASSERT_FALSE(result.is_error, "View of an empty list should succeed.")
	result = tool.execute(brain, list("command" = AI_API_TASK_COMMAND_SET, "items" = list(list("text" = "Step one"))))
	TEST_ASSERT_FALSE(result.is_error, "Set should succeed.")
	result = tool.execute(brain, list("command" = AI_API_TASK_COMMAND_UPDATE, "index" = 1, "status" = AI_API_TASK_DONE))
	TEST_ASSERT_FALSE(result.is_error, "Update should succeed.")
	result = tool.execute(brain, list("command" = AI_API_TASK_COMMAND_UPDATE, "index" = 9, "status" = AI_API_TASK_DONE))
	TEST_ASSERT_TRUE(result.is_error, "Update out of range should be an error.")
	TEST_ASSERT_EQUAL(brain.get_task_list().statuses[1], AI_API_TASK_DONE, "The brain should keep the list.")
	result = tool.execute(brain, list("command" = AI_API_TASK_COMMAND_CLEAR))
	TEST_ASSERT_FALSE(result.is_error, "Clear should succeed.")
	qdel(tool)
	qdel(brain)
