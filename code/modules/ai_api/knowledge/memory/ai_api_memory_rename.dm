// The rename command. BYOND cannot move files, so a rename copies each file and then deletes the original.

/// Renames a file or directory. Both paths are already parsed, or null when invalid.
/datum/ai_api_memory_store/proc/rename_path(list/old_parsed, list/new_parsed, list/input)
	if(!old_parsed)
		return fail_result(ai_api_memory_invalid_path_text(input["old_path"]))
	var/old_path = old_parsed[AI_API_MEMORY_PATH_TEXT]
	if(old_path == AI_API_MEMORY_VIRTUAL_ROOT)
		return fail_result("Error: /memories itself cannot be renamed.")
	var/is_file = old_parsed[AI_API_MEMORY_PATH_IS_FILE]
	if(is_file ? !file_exists(old_path) : !directory_exists(old_path))
		return fail_result(ai_api_memory_missing_path_text(old_path))
	if(!new_parsed || new_parsed[AI_API_MEMORY_PATH_IS_FILE] != is_file)
		return fail_result("Error: new_path [istext(input["new_path"]) ? "\"[copytext(input["new_path"], 1, AI_API_MEMORY_ERROR_ECHO_LENGTH + 1)]\" " : ""]must be a valid [is_file ? "file path ending in .md or .txt" : "directory path"] under /memories, like the old path.")
	var/new_path = new_parsed[AI_API_MEMORY_PATH_TEXT]
	if(is_file ? file_exists(new_path) : directory_exists(new_path))
		return fail_result("Error: The destination [new_path] already exists")
	if(!is_file && findtext(new_path, "[old_path]/") == 1)
		return fail_result("Error: A directory cannot be moved into itself.")
	var/list/moves = plan_moves(old_path, new_path, is_file)
	if(!moves)
		return fail_result("Error: that would put files deeper than [AI_API_MEMORY_MAX_FOLDER_DEPTH] folders.")
	for(var/source_path in moves)
		if(!write_file(moves[source_path], read_file(source_path)))
			return fail_result("Error: the file could not be written. Try again; if it keeps failing, the server's storage is unavailable.")
	delete_path(old_path, is_file)
	return ok_result("Successfully renamed [old_path] to [new_path]")

/// Returns an assoc list of old file path to new file path, or null if a new path would not be valid.
/datum/ai_api_memory_store/proc/plan_moves(old_path, new_path, is_file)
	if(is_file)
		return list("[old_path]" = new_path)
	var/list/moves = list()
	for(var/file_path in list_files(old_path, length(splittext(old_path, "/")) - 2))
		var/moved_path = "[new_path][copytext(file_path, length(old_path) + 1)]"
		var/list/parsed = ai_api_memory_parse_path(moved_path)
		if(!parsed || parsed[AI_API_MEMORY_PATH_TEXT] != moved_path)
			return null
		moves[file_path] = moved_path
	return moves
