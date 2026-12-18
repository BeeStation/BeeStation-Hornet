// The task_list tool: the model's working checklist for jobs with several steps.

/// Lets the model keep a checklist that stays in view after compaction.
/datum/ai_api_tool/task_list
	name = "task_list"
	description = "Working checklist for jobs over 3 steps: set it first, keep one item in_progress, mark done only after checking. Shown every turn, also after compaction."

/datum/ai_api_tool/task_list/build_input_schema()
	var/list/item_schema = make_schema(list(
		"text" = text_property("Short, specific; include coordinates.", AI_API_TASK_LIST_MAX_TEXT),
		"status" = choice_property("Default pending.", ai_api_task_statuses()),
	), list("text"))
	return make_schema(list(
		"command" = choice_property("set replaces the list (items); update changes one item (index, status); add appends (text); clear; view.", list(AI_API_TASK_COMMAND_SET, AI_API_TASK_COMMAND_UPDATE, AI_API_TASK_COMMAND_ADD, AI_API_TASK_COMMAND_CLEAR, AI_API_TASK_COMMAND_VIEW)),
		"items" = list("type" = "array", "description" = "For set: whole list, in order.", "maxItems" = AI_API_TASK_LIST_MAX_ITEMS, "items" = item_schema),
		"index" = number_property("For update: item number from 1.", 1, AI_API_TASK_LIST_MAX_ITEMS),
		"status" = choice_property("For update or add.", ai_api_task_statuses()),
		"text" = text_property("For add: new item.", AI_API_TASK_LIST_MAX_TEXT),
	), list("command"))

/datum/ai_api_tool/task_list/execute(datum/ai_api_brain/brain, list/input)
	var/command = get_choice_arg(input, "command", list(AI_API_TASK_COMMAND_SET, AI_API_TASK_COMMAND_UPDATE, AI_API_TASK_COMMAND_ADD, AI_API_TASK_COMMAND_CLEAR, AI_API_TASK_COMMAND_VIEW))
	if(!command)
		return error("command must be one of: set, update, add, clear, view, not [echo_text(input?["command"])].")
	var/datum/ai_api_task_list/list_datum = brain.get_task_list()
	var/problem
	switch(command)
		if(AI_API_TASK_COMMAND_SET)
			problem = list_datum.set_items(input["items"])
		if(AI_API_TASK_COMMAND_UPDATE)
			problem = list_datum.update_status(input["index"], input["status"])
		if(AI_API_TASK_COMMAND_ADD)
			problem = list_datum.add_item(input["text"], isnull(input["status"]) ? AI_API_TASK_PENDING : input["status"])
		if(AI_API_TASK_COMMAND_CLEAR)
			list_datum.clear()
	if(problem)
		return error(problem)
	return success(list_datum.get_view_text())
