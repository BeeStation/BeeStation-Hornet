// Procs for the owner and admins to look at and clear the AI's memories. The control menu calls these.

/// Text listing every memory file with its size, and how full memory is.
/proc/ai_api_memory_listing()
	if(IsAdminAdvancedProcCall())
		return "Not permitted."
	var/datum/ai_api_memory_store/store = ai_api_memory_get_store()
	var/list/files = store.list_files()
	if(!length(files))
		return "No memories are stored."
	var/list/lines = list()
	var/total = 0
	for(var/file_path in sortTim(files, GLOBAL_PROC_REF(cmp_text_asc)))
		var/size = length(store.read_file(file_path))
		total += size
		lines += "[file_path] ([size] characters)"
	lines += "[length(files)] of [AI_API_MEMORY_MAX_FILES] files, [total] of [AI_API_MEMORY_MAX_TOTAL_CHARS] characters."
	return jointext(lines, "\n")

/// Content of one memory file as text. The path is validated like the model's.
/proc/ai_api_memory_read(path)
	if(IsAdminAdvancedProcCall())
		return "Not permitted."
	var/list/parsed = ai_api_memory_parse_path(path)
	if(!parsed || !parsed[AI_API_MEMORY_PATH_IS_FILE])
		return "That is not a valid memory file path."
	var/content = ai_api_memory_get_store().read_file(parsed[AI_API_MEMORY_PATH_TEXT])
	if(isnull(content))
		return "That file does not exist."
	return content

/// Deletes memories and returns the number of files removed. Without include_persistent only /memories/round goes.
/proc/ai_api_memory_wipe(include_persistent = FALSE)
	if(IsAdminAdvancedProcCall())
		return 0
	return ai_api_memory_get_store().wipe(include_persistent)
