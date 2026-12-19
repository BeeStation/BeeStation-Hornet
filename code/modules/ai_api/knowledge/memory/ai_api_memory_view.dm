// The view command and the text formatting it needs.

/// A successful command result.
/datum/ai_api_memory_store/proc/ok_result(text)
	return list(TRUE, text)

/// A failed command result.
/datum/ai_api_memory_store/proc/fail_result(text)
	return list(FALSE, text)

/// The lines of a file. A final newline does not start another line.
/datum/ai_api_memory_store/proc/split_lines(content)
	if(!length(content))
		return list()
	var/list/lines = splittext(content, "\n")
	if(!length(lines[length(lines)]))
		lines.len--
	return lines

/// Views a file or a directory. view_range is the model's list, or null.
/datum/ai_api_memory_store/proc/view_path(list/parsed, view_range)
	var/virtual_path = parsed[AI_API_MEMORY_PATH_TEXT]
	if(!parsed[AI_API_MEMORY_PATH_IS_FILE])
		if(virtual_path != AI_API_MEMORY_VIRTUAL_ROOT && !directory_exists(virtual_path))
			return fail_result(ai_api_memory_missing_path_text(virtual_path))
		return ok_result(format_directory(virtual_path))
	var/content = read_file(virtual_path)
	if(isnull(content))
		return fail_result(ai_api_memory_missing_path_text(virtual_path))
	return format_file(virtual_path, content, view_range)

/// Text of a file with line numbers, limited to the requested range.
/datum/ai_api_memory_store/proc/format_file(virtual_path, content, view_range)
	var/list/lines = split_lines(content)
	var/first = 1
	var/last = length(lines)
	if(!isnull(view_range))
		if(!islist(view_range) || length(view_range) != 2 || !isnum(view_range[1]) || !isnum(view_range[2]))
			return fail_result("Error: view_range must be \[start line, end line]. Use -1 as the end line to read to the end.")
		first = round(view_range[1])
		if(round(view_range[2]) != -1)
			last = min(last, round(view_range[2]))
		if(first < 1 || first > length(lines) || last < first)
			return fail_result("Error: invalid view_range [first], [last]. The file has [length(lines)] lines.")
	var/list/numbered = list("Here's the content of [virtual_path] with line numbers:")
	for(var/line_number in first to last)
		numbered += "[pad_line_number(line_number)]\t[lines[line_number]]"
	return ok_result(truncate_view(jointext(numbered, "\n")))

/// Right aligns a line number to the width the tool documentation specifies.
/datum/ai_api_memory_store/proc/pad_line_number(number)
	var/text = "[number]"
	while(length(text) < AI_API_MEMORY_LINE_NUMBER_WIDTH)
		text = " [text]"
	return text

/// Cuts long output and says how to read the rest.
/datum/ai_api_memory_store/proc/truncate_view(text)
	if(length(text) <= AI_API_MEMORY_VIEW_MAX_CHARS)
		return text
	return "[copytext(text, 1, AI_API_MEMORY_VIEW_MAX_CHARS + 1)]\n[AI_API_MEMORY_VIEW_TRUNCATED_NOTE]"

/// Directory listing: the directory and what is up to AI_API_MEMORY_LISTING_DEPTH levels below it, with sizes.
/datum/ai_api_memory_store/proc/format_directory(virtual_dir)
	var/base_segments = length(splittext(virtual_dir, "/"))
	var/list/sizes = list()
	sizes[virtual_dir] = 0
	for(var/file_path in list_files(virtual_dir, base_segments - 2))
		var/file_size = length(read_file(file_path))
		sizes[virtual_dir] += file_size
		var/entry = file_path
		while(length(entry) > length(virtual_dir))
			if(length(splittext(entry, "/")) - base_segments <= AI_API_MEMORY_LISTING_DEPTH)
				sizes[entry] += file_size
			entry = copytext(entry, 1, findlasttext(entry, "/"))
	var/list/paths = list()
	for(var/entry_path in sizes)
		paths += entry_path
	paths = sortTim(paths, GLOBAL_PROC_REF(cmp_text_asc))
	var/list/lines = list("Here're the files and directories up to [AI_API_MEMORY_LISTING_DEPTH] levels deep in [virtual_dir], excluding hidden items and node_modules:")
	for(var/entry_path in paths)
		lines += "[format_size(sizes[entry_path])]\t[entry_path]"
	return jointext(lines, "\n")

/// Size in kilobytes with one decimal, like "4.0K".
/datum/ai_api_memory_store/proc/format_size(size)
	var/whole = round(size / AI_API_MEMORY_BYTES_PER_KB)
	var/tenth = round((size % AI_API_MEMORY_BYTES_PER_KB) * 10 / AI_API_MEMORY_BYTES_PER_KB)
	return "[whole].[tenth]K"

/// One line naming the memory files with their sizes, for the model's state block, or "" when the memory is empty.
/datum/ai_api_memory_store/proc/get_summary_line()
	var/list/files = list_files()
	if(!length(files))
		return ""
	var/list/entries = list()
	for(var/file_index in 1 to min(length(files), AI_API_MEMORY_SUMMARY_MAX_FILES))
		var/file_path = files[file_index]
		entries += "[copytext(file_path, length(AI_API_MEMORY_ROOT_PATH) + 2)] ([format_size(length(read_file(file_path)))])"
	var/hidden = length(files) - length(entries)
	return "Memory files: [entries.Join(", ")][hidden > 0 ? " and [hidden] more" : ""]."
