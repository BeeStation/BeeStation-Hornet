// The memory tool: Anthropic's built-in memory_20250818 tool, backed by /datum/ai_api_memory_store.

/// Commands that change memory. These are written to the activity log.
GLOBAL_LIST_INIT(ai_api_memory_mutating_commands, list("create", "str_replace", "insert", "delete", "rename"))

/// Lets the model keep notes between turns and rounds. Notes are untrusted: laws override them.
/datum/ai_api_tool/memory
	name = "memory"

/// Anthropic-provided tool: a bare typed definition with no schema.
/datum/ai_api_tool/memory/get_definition()
	return list("type" = "memory_20250818", "name" = "memory")

/datum/ai_api_tool/memory/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_memory_store/store = ai_api_memory_get_store()
	var/list/result = store.run_command(input)
	if(!result[AI_API_MEMORY_RESULT_OK])
		return error(result[AI_API_MEMORY_RESULT_TEXT])
	var/command = input["command"]
	if(command in GLOB.ai_api_memory_mutating_commands)
		SSai_api.log_activity(brain.source_name, AI_API_ACTIVITY_MEMORY_WRITE, describe_write(input))
	return success(result[AI_API_MEMORY_RESULT_TEXT])

/// One line for the activity log: the command, the path and a short excerpt of the content written.
/datum/ai_api_tool/memory/proc/describe_write(list/input)
	var/command = input["command"]
	var/path_text = command == "rename" ? "[input["old_path"]] -> [input["new_path"]]" : "[input["path"]]"
	var/content
	switch(command)
		if("create")
			content = input["file_text"]
		if("str_replace")
			content = input["new_str"]
		if("insert")
			content = input["insert_text"]
	var/excerpt = istext(content) ? replacetext(copytext(content, 1, AI_API_MEMORY_LOG_EXCERPT_CHARS + 1), "\n", " ") : ""
	return "[command] [copytext(path_text, 1, AI_API_MEMORY_MAX_PATH_LENGTH * 2 + 1)][length(excerpt) ? ": [excerpt]" : ""]"
