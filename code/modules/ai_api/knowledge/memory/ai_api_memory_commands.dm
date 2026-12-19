// The commands of the memory tool. Each returns list(success, text) made by ok_result() / fail_result().

/**
 * Runs one memory tool command.
 *
 * input is the model's input object: command plus the fields that command uses. Everything in it is untrusted.
 */
/datum/ai_api_memory_store/proc/run_command(list/input)
	if(!islist(input))
		return fail_result("Error: the input must be an object.")
	var/command = input["command"]
	if(!(command in AI_API_MEMORY_COMMANDS))
		return fail_result("Error: unknown command [istext(command) ? "\"[copytext(command, 1, AI_API_MEMORY_ERROR_ECHO_LENGTH + 1)]\"" : "(none given)"]. Use one of: view, create, str_replace, insert, delete, rename.")
	if(command == "rename")
		return rename_path(ai_api_memory_parse_path(input["old_path"]), ai_api_memory_parse_path(input["new_path"]), input)
	var/list/parsed = ai_api_memory_parse_path(input["path"])
	if(!parsed)
		return fail_result(ai_api_memory_invalid_path_text(input["path"]))
	switch(command)
		if("view")
			return view_path(parsed, input["view_range"])
		if("create")
			return create_file(parsed, input["file_text"])
		if("str_replace")
			return replace_text(parsed, input["old_str"], input["new_str"])
		if("insert")
			return insert_text(parsed, input["insert_line"], input["insert_text"])
		if("delete")
			return delete_memory(parsed)
	return fail_result("Error: the command could not be run.")

/// Creates a file, replacing it if it exists.
/datum/ai_api_memory_store/proc/create_file(list/parsed, file_text)
	var/virtual_path = parsed[AI_API_MEMORY_PATH_TEXT]
	if(!parsed[AI_API_MEMORY_PATH_IS_FILE])
		return fail_result("Error: [virtual_path] is not a file path. Name the file to create, ending in .md or .txt, such as [virtual_path]/notes.md.")
	if(!istext(file_text))
		return fail_result("Error: file_text is required and must be text. Pass the content of the new file.")
	return save_file(virtual_path, file_text, "File created successfully at: [virtual_path]")

/// Writes content to a file after checking the caps. success_text is returned when it worked.
/datum/ai_api_memory_store/proc/save_file(virtual_path, content, success_text)
	var/problem = capacity_error(read_file(virtual_path), length(content))
	if(problem)
		return fail_result(problem)
	if(!write_file(virtual_path, content))
		return fail_result("Error: the file could not be written. Try again; if it keeps failing, the server's storage is unavailable.")
	return ok_result(success_text)

/// Replaces the one occurrence of old_str in a file.
/datum/ai_api_memory_store/proc/replace_text(list/parsed, old_str, new_str)
	var/virtual_path = parsed[AI_API_MEMORY_PATH_TEXT]
	var/content = parsed[AI_API_MEMORY_PATH_IS_FILE] ? read_file(virtual_path) : null
	if(isnull(content))
		return fail_result(ai_api_memory_missing_path_text(virtual_path))
	if(!istext(old_str) || !length(old_str))
		return fail_result("Error: old_str is required and must be non-empty text: the exact text in the file to replace. View the file to copy it.")
	if(!istext(new_str))
		new_str = ""
	var/list/positions = find_occurrences(content, old_str)
	if(!length(positions))
		return fail_result("No replacement was performed, old_str `[copytext(old_str, 1, AI_API_MEMORY_ERROR_ECHO_LENGTH + 1)]` did not appear verbatim in [virtual_path].")
	if(length(positions) > 1)
		var/list/line_numbers = list()
		for(var/position in positions)
			line_numbers += line_number_at(content, position)
		return fail_result("No replacement was performed. Multiple occurrences of old_str `[copytext(old_str, 1, AI_API_MEMORY_ERROR_ECHO_LENGTH + 1)]` in lines: [jointext(line_numbers, ", ")]. Please ensure it is unique")
	var/position = positions[1]
	var/edited = "[copytext(content, 1, position)][new_str][copytext(content, position + length(old_str))]"
	return save_file(virtual_path, edited, "The memory file has been edited.")

/// Positions of the non-overlapping, case sensitive occurrences of needle in text.
/datum/ai_api_memory_store/proc/find_occurrences(text, needle)
	. = list()
	var/position = findtextEx(text, needle)
	while(position)
		. += position
		position = findtextEx(text, needle, position + length(needle))

/// Line number of a character position in text.
/datum/ai_api_memory_store/proc/line_number_at(text, position)
	var/line_number = 1
	var/newline = findtext(text, "\n")
	while(newline && newline < position)
		line_number++
		newline = findtext(text, "\n", newline + 1)
	return line_number

/// Inserts text after a line of a file. Line 0 inserts at the start, and a line past the end inserts at the end.
/datum/ai_api_memory_store/proc/insert_text(list/parsed, insert_line, text_to_insert)
	var/virtual_path = parsed[AI_API_MEMORY_PATH_TEXT]
	var/content = parsed[AI_API_MEMORY_PATH_IS_FILE] ? read_file(virtual_path) : null
	if(isnull(content))
		return fail_result(ai_api_memory_missing_path_text(virtual_path))
	if(!istext(text_to_insert))
		return fail_result("Error: insert_text is required and must be text: the line to insert.")
	var/list/lines = split_lines(content)
	if(!isnum(insert_line) || insert_line < 0)
		return fail_result("Error: Invalid `insert_line` parameter: [isnum(insert_line) ? insert_line : "not a number"]. It should be 0 or more: the line to insert after, or 0 for the start. A number past the end inserts at the end of the file (\[0, [length(lines)]]).")
	var/clamped_line = min(round(insert_line), length(lines))
	lines.Insert(clamped_line + 1, text_to_insert)
	var/edited = "[jointext(lines, "\n")]\n"
	return save_file(virtual_path, edited, "The file [virtual_path] has been edited[clamped_line < insert_line ? ": line [insert_line] is past the end, so the text went at the end, after line [clamped_line]" : ""].")

/// Deletes a file or a directory with its contents. /memories itself cannot be deleted.
/datum/ai_api_memory_store/proc/delete_memory(list/parsed)
	var/virtual_path = parsed[AI_API_MEMORY_PATH_TEXT]
	if(virtual_path == AI_API_MEMORY_VIRTUAL_ROOT)
		return fail_result("Error: /memories itself cannot be deleted.")
	var/is_file = parsed[AI_API_MEMORY_PATH_IS_FILE]
	if(is_file ? !file_exists(virtual_path) : !directory_exists(virtual_path))
		return fail_result(ai_api_memory_missing_path_text(virtual_path))
	delete_path(virtual_path, is_file)
	return ok_result("Successfully deleted [virtual_path]")
