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
	path = LOWER_TEXT(path)
	var/list/segments = splittext(path, "/")
	// "/memories/a/" splits to ("", "memories", "a", ""): a leading slash and an optional trailing slash.
	if(length(segments) < 2 || segments[1] != "" || "/[segments[2]]" != AI_API_MEMORY_ROOT_PATH)
		return null
	var/has_trailing_slash = length(segments) > 2 && segments[length(segments)] == ""
	if(has_trailing_slash)
		segments.Cut(length(segments))
	var/list/names = segments.Copy(3)
	if(!length(names))
		return list(AI_API_MEMORY_ROOT_PATH, FALSE)
	var/last_name = names[length(names)]
	var/is_file = !has_trailing_slash && !!findtext(last_name, ".")
	var/folder_count = is_file ? length(names) - 1 : length(names)
	if(folder_count > AI_API_MEMORY_MAX_FOLDER_DEPTH)
		return null
	for(var/i in 1 to folder_count)
		if(!ai_api_memory_is_valid_name(names[i]))
			return null
	if(is_file && !ai_api_memory_is_valid_file_name(last_name))
		return null
	var/canonical = "[AI_API_MEMORY_ROOT_PATH]/[names.Join("/")]"
	if(ai_api_memory_has_reserved_name(canonical))
		return null
	return list(canonical, is_file)

/// Whether the text is a non-empty folder name or file stem made only of allowed characters.
/proc/ai_api_memory_is_valid_name(name)
	if(!length(name))
		return FALSE
	for(var/i in 1 to length(name))
		if(!findtext(AI_API_MEMORY_NAME_CHARACTERS, copytext(name, i, i + 1)))
			return FALSE
	return TRUE

/// Whether the text is a valid stem followed by exactly one dot and an allowed extension.
/proc/ai_api_memory_is_valid_file_name(name)
	var/list/parts = splittext(name, ".")
	if(length(parts) != 2)
		return FALSE
	return ai_api_memory_is_valid_name(parts[1]) && (parts[2] in AI_API_MEMORY_EXTENSIONS)

/// Whether a segment of the path, ignoring any extension, is a reserved device name.
/proc/ai_api_memory_has_reserved_name(path)
	for(var/segment in splittext(path, "/"))
		var/dot = findtext(segment, ".")
		var/stem = dot ? copytext(segment, 1, dot) : segment
		if(stem in GLOB.ai_api_memory_reserved_names)
			return TRUE
	return FALSE

/// Text sent back for a path that is not an allowed memory path. Says what the allowed form is.
/proc/ai_api_memory_invalid_path_text(raw_path)
	var/shown = istext(raw_path) ? replacetext(copytext(raw_path, 1, AI_API_MEMORY_ERROR_ECHO_LENGTH + 1), "\n", " ") : "(not text)"
	return "Error: the path \"[shown]\" is not allowed. Paths must start with /memories, use only letters, digits, - and _ in names, go at most [AI_API_MEMORY_MAX_FOLDER_DEPTH] folders deep and end files in .md or .txt, for example /memories/notes/crew.md. View /memories to see what exists."

/// Text sent back for a path that is valid but does not exist. The raw input is cut short before it is echoed.
/proc/ai_api_memory_missing_path_text(raw_path)
	var/shown = istext(raw_path) ? replacetext(copytext(raw_path, 1, AI_API_MEMORY_MAX_PATH_LENGTH + 1), "\n", " ") : ""
	return "The path [shown] does not exist. Please provide a valid path."
