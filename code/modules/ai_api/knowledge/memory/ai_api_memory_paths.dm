// Validation of paths sent by the model. Every path argument goes through ai_api_memory_parse_path() and nothing else.

/// Folder and file names Windows treats as devices. A server on Windows would open the device instead of a file.
GLOBAL_LIST_INIT(ai_api_memory_reserved_names, list("con", "prn", "aux", "nul", "com1", "com2", "com3", "com4", "com5", "com6", "com7", "com8", "com9", "lpt1", "lpt2", "lpt3", "lpt4", "lpt5", "lpt6", "lpt7", "lpt8", "lpt9"))

/**
 * Checks a path from the model and returns it in canonical form, or null if it is not acceptable.
 *
 * Input is lowercased first, so "/Memories/Notes.MD" is accepted as "/memories/notes.md". Anything else is rejected:
 * other roots, "..", dots outside the extension, backslashes, "%", "~", colons, spaces, non-text, more than
 * AI_API_MEMORY_MAX_FOLDER_DEPTH folders, extensions other than .md and .txt, and reserved device names.
 * The canonical path has no trailing slash. Returns list(path text, is file).
 */
/proc/ai_api_memory_parse_path(path)
	if(!istext(path) || !length(path) || length(path) > AI_API_MEMORY_MAX_PATH_LENGTH)
		return null
	path = lowertext(path)
	var/is_file = FALSE
	var/regex/matcher = regex(AI_API_MEMORY_FILE_REGEX)
	if(matcher.Find(path) && matcher.match == path)
		is_file = TRUE
	else
		matcher = regex(AI_API_MEMORY_DIR_REGEX)
		// $ also matches before a final newline, so the match must be the whole input.
		if(!matcher.Find(path) || matcher.match != path)
			return null
		if(copytext(path, -1) == "/")
			path = copytext(path, 1, -1)
	if(ai_api_memory_has_reserved_name(path))
		return null
	return list(path, is_file)

/// Whether a segment of the path, ignoring any extension, is a reserved device name.
/proc/ai_api_memory_has_reserved_name(path)
	for(var/segment in splittext(path, "/"))
		var/dot = findtext(segment, ".")
		var/stem = dot ? copytext(segment, 1, dot) : segment
		if(stem in GLOB.ai_api_memory_reserved_names)
			return TRUE
	return FALSE

/// Text sent back for a path that is invalid or does not exist. The raw input is cut short before it is echoed.
/proc/ai_api_memory_missing_path_text(raw_path)
	var/shown = istext(raw_path) ? copytext(raw_path, 1, AI_API_MEMORY_MAX_PATH_LENGTH + 1) : ""
	return "The path [shown] does not exist. Please provide a valid path."
