/**
 * The files behind the AI's memory tool.
 *
 * Virtual paths ("/memories/lessons/doors.md", always already validated by ai_api_memory_parse_path) map onto
 * real files below root. This file does the file handling and the caps; the commands are in ai_api_memory_commands.dm
 * and ai_api_memory_view.dm.
 *
 * Folder /memories/round is scratch for the current round. It is wiped when a live store is created and again when
 * the round starts if it had not started yet. Everything else persists across rounds.
 */
GLOBAL_DATUM(ai_api_memory_store, /datum/ai_api_memory_store)
GLOBAL_PROTECT(ai_api_memory_store)

/// The one store that uses the real memory directory. Created on first use.
/proc/ai_api_memory_get_store()
	RETURN_TYPE(/datum/ai_api_memory_store)
	if(!GLOB.ai_api_memory_store)
		GLOB.ai_api_memory_store = new /datum/ai_api_memory_store(AI_API_MEMORY_ROOT_DIR, TRUE)
	return GLOB.ai_api_memory_store

GENERAL_PROTECT_DATUM(/datum/ai_api_memory_store)

/datum/ai_api_memory_store
	/// Real directory, relative to the world, without a trailing slash. Tests give their own.
	var/root

/**
 * Makes a store.
 *
 * root: real directory to keep the files in.
 * live: TRUE for the real store. It wipes the round scratch folder now and again when the round starts.
 */
/datum/ai_api_memory_store/New(root, live = FALSE)
	src.root = root
	if(!live)
		return
	wipe(FALSE)
	if(SSticker.current_state < GAME_STATE_PLAYING)
		RegisterSignal(SSticker, COMSIG_TICKER_ROUND_STARTING, PROC_REF(on_round_starting))

/datum/ai_api_memory_store/proc/on_round_starting(datum/source)
	SIGNAL_HANDLER
	wipe(FALSE)
	UnregisterSignal(SSticker, COMSIG_TICKER_ROUND_STARTING)

/// Real file path of a virtual file, or null if the path does not pass ai_api_memory_parse_path(). Nothing outside root is ever reachable.
/datum/ai_api_memory_store/proc/real_file(virtual_path)
	var/list/parsed = ai_api_memory_parse_path(virtual_path)
	if(!parsed)
		return null
	return "[root][copytext(parsed[AI_API_MEMORY_PATH_TEXT], length(AI_API_MEMORY_VIRTUAL_ROOT) + 1)]"

/// Real directory path of a virtual directory, with the trailing slash BYOND wants. Null if the path is invalid.
/datum/ai_api_memory_store/proc/real_directory(virtual_path)
	var/real = real_file(virtual_path)
	if(isnull(real))
		return null
	return "[real]/"

/// Whether a virtual directory exists.
/datum/ai_api_memory_store/proc/directory_exists(virtual_path)
	var/real = real_directory(virtual_path)
	return !isnull(real) && !!fexists(real)

/// Whether a virtual file exists.
/datum/ai_api_memory_store/proc/file_exists(virtual_path)
	var/real = real_file(virtual_path)
	return !isnull(real) && !!fexists(real)

/// Content of a virtual file, or null if it does not exist.
/datum/ai_api_memory_store/proc/read_file(virtual_path)
	var/real = real_file(virtual_path)
	if(isnull(real) || !fexists(real))
		return null
	return file2text(real) || ""

/// Writes a virtual file, replacing it. Returns whether it exists afterwards. Caps are the caller's job.
/datum/ai_api_memory_store/proc/write_file(virtual_path, content)
	if(IsAdminAdvancedProcCall())
		return FALSE
	var/real = real_file(virtual_path)
	if(isnull(real))
		return FALSE
	ensure_parent_directory(virtual_path)
	fdel(real)
	rustg_file_write(content, real)
	return !!fexists(real)

/// Makes sure the folder of a virtual file exists. BYOND creates folders when it appends to a file in them.
/datum/ai_api_memory_store/proc/ensure_parent_directory(virtual_path)
	if(IsAdminAdvancedProcCall())
		return
	var/parent = copytext(virtual_path, 1, findlasttext(virtual_path, "/"))
	var/real = real_directory(parent)
	if(!isnull(real) && !fexists(real))
		text2file("", "[real].keep")

/// Deletes a virtual file or a directory with everything in it.
/datum/ai_api_memory_store/proc/delete_path(virtual_path, is_file)
	if(IsAdminAdvancedProcCall())
		return FALSE
	var/real = is_file ? real_file(virtual_path) : real_directory(virtual_path)
	if(isnull(real))
		return FALSE
	return !!fdel(real)

/**
 * Virtual paths of every file under a virtual directory, as far down as the folder limit allows.
 *
 * depth is how many folders deep virtual_dir is, 0 for /memories. Names that could not have been made through the
 * tool are skipped.
 */
/datum/ai_api_memory_store/proc/list_files(virtual_dir = AI_API_MEMORY_VIRTUAL_ROOT, depth = 0)
	. = list()
	if(depth > AI_API_MEMORY_MAX_FOLDER_DEPTH)
		return
	var/real = real_directory(virtual_dir)
	if(isnull(real))
		return
	for(var/entry in flist(real))
		var/candidate = "[virtual_dir]/[entry]"
		if(copytext(entry, -1) == "/")
			. += list_files(copytext(candidate, 1, -1), depth + 1)
			continue
		var/list/parsed = ai_api_memory_parse_path(candidate)
		if(parsed && parsed[AI_API_MEMORY_PATH_IS_FILE] && parsed[AI_API_MEMORY_PATH_TEXT] == candidate)
			. += candidate

/// Returns list(file count, total characters).
/datum/ai_api_memory_store/proc/get_usage()
	var/list/files = list_files()
	var/total = 0
	for(var/file_path in files)
		total += length(read_file(file_path))
	return list(length(files), total)

/**
 * Checks that a file of new_length characters fits, given what is there already.
 *
 * old_content is the current content, or null if the file is new. Returns an error text, or null if it fits.
 */
/datum/ai_api_memory_store/proc/capacity_error(old_content, new_length)
	if(new_length > AI_API_MEMORY_MAX_FILE_CHARS)
		return "Error: that would make the file [new_length] characters long. The limit is [AI_API_MEMORY_MAX_FILE_CHARS]."
	var/list/usage = get_usage()
	if(isnull(old_content) && usage[1] >= AI_API_MEMORY_MAX_FILES)
		return "Error: memory is full ([AI_API_MEMORY_MAX_FILES] files). Delete a file first."
	if(usage[2] - length(old_content) + new_length > AI_API_MEMORY_MAX_TOTAL_CHARS)
		return "Error: memory is full ([AI_API_MEMORY_MAX_TOTAL_CHARS] characters). Delete or shorten other files first."
	return null

/**
 * Deletes memories and returns how many files that was.
 *
 * With include_persistent everything goes, otherwise only /memories/round.
 */
/datum/ai_api_memory_store/proc/wipe(include_persistent)
	if(IsAdminAdvancedProcCall())
		return 0
	var/virtual_dir = include_persistent ? AI_API_MEMORY_VIRTUAL_ROOT : AI_API_MEMORY_SCRATCH_VIRTUAL
	var/depth = include_persistent ? 0 : 1
	var/count = length(list_files(virtual_dir, depth))
	fdel(real_directory(virtual_dir))
	return count
