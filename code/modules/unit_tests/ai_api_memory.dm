/// Real directory the memory tests use instead of the real memories.
#define AI_API_MEMORY_TEST_ROOT "data/ai_api/unit_test_memories"

/// Text of the given length.
/proc/ai_api_memory_test_filler(count)
	var/list/characters = list()
	for(var/i in 1 to count)
		characters += "a"
	return jointext(characters, "")

/// Checks that the path validator accepts normal paths and rejects every kind of escape.
/datum/unit_test/ai_api_memory_paths

/datum/unit_test/ai_api_memory_paths/Run()
	var/list/valid = list(
		"/memories" = "/memories",
		"/memories/" = "/memories",
		"/memories/a.md" = "/memories/a.md",
		"/memories/Notes.TXT" = "/memories/notes.txt",
		"/memories/round" = "/memories/round",
		"/memories/lessons/doors_2-b.md" = "/memories/lessons/doors_2-b.md",
		"/memories/a/b/c.md" = "/memories/a/b/c.md",
		"/memories/a/b/" = "/memories/a/b",
	)
	for(var/input in valid)
		var/list/parsed = ai_api_memory_parse_path(input)
		TEST_ASSERT_NOTNULL(parsed, "[input] should be accepted.")
		TEST_ASSERT_EQUAL(parsed[AI_API_MEMORY_PATH_TEXT], valid[input], "[input] should be canonicalised.")
	TEST_ASSERT_TRUE(ai_api_memory_parse_path("/memories/a.md")[AI_API_MEMORY_PATH_IS_FILE], "A .md path is a file.")
	TEST_ASSERT_FALSE(ai_api_memory_parse_path("/memories/a")[AI_API_MEMORY_PATH_IS_FILE], "A path without extension is a directory.")

	var/list/invalid = list(
		"", "/", "memories/a.md", "/memoriesx", "/memoriesx/a.md", "/memories/../x.md", "/memories/..", "/memories/a/../../x.md",
		"/memories/./a.md", "/../memories/a.md", "/etc/passwd", "/memories/a.md/", "/memories//a.md", "//memories/a.md",
		"/memories/%2e%2e/a.md", "/memories/a%2emd", "/memories/a.md%00", "/memories\\a.md", "\\memories\\a.md", "/memories/~/a.md",
		"/memories/C:/a.md", "c:/memories/a.md", "/memories/a.exe", "/memories/a.md.exe", "/memories/a.dm", "/memories/.md",
		"/memories/.hidden.md", "/memories/a b.md", "/memories/a.md\n", "/memories/a\n/b.md", "/memories/a/b/c/d.md", "/memories/a/b/c/",
		"/memories/con.md", "/memories/nul/a.md", "/memories/lpt1.txt", "/memories/a.MD.txt", "/memories/é.md", "/memories/a;b.md",
		"/memories/a.md\t", " /memories/a.md", "/memories/a.md ", "/memories/a*.md", "/memories/a?.md", "/memories/a:b.md",
	)
	for(var/input in invalid)
		TEST_ASSERT_NULL(ai_api_memory_parse_path(input), "[replacetext(input, "\n", "\\n")] must be rejected.")
	TEST_ASSERT_NULL(ai_api_memory_parse_path(null), "null must be rejected.")
	TEST_ASSERT_NULL(ai_api_memory_parse_path(5), "A number must be rejected.")
	TEST_ASSERT_NULL(ai_api_memory_parse_path(list("/memories/a.md")), "A list must be rejected.")
	var/long_path = "/memories/[ai_api_memory_test_filler(AI_API_MEMORY_MAX_PATH_LENGTH)].md"
	TEST_ASSERT_NULL(ai_api_memory_parse_path(long_path), "A path over the length cap must be rejected.")

/// Checks every command against a temporary store.
/datum/unit_test/ai_api_memory_commands
	/// Store in a temporary directory.
	var/datum/ai_api_memory_store/store

/datum/unit_test/ai_api_memory_commands/Destroy()
	fdel("[AI_API_MEMORY_TEST_ROOT]/")
	store = null
	return ..()

/// Runs a command and returns its text, returning its text.
/datum/unit_test/ai_api_memory_commands/proc/run_memory_command(list/input)
	var/list/result = store.run_command(input)
	return result[AI_API_MEMORY_RESULT_TEXT]

/// Whether a command succeeds.
/datum/unit_test/ai_api_memory_commands/proc/works(list/input)
	return store.run_command(input)[AI_API_MEMORY_RESULT_OK]

/datum/unit_test/ai_api_memory_commands/Run()
	fdel("[AI_API_MEMORY_TEST_ROOT]/")
	store = new /datum/ai_api_memory_store(AI_API_MEMORY_TEST_ROOT)

	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "create", "path" = "/memories/notes/a.md", "file_text" = "one\ntwo\nthree\n")), "File created successfully at: /memories/notes/a.md", "create text")
	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "view", "path" = "/memories/notes/a.md")), "Here's the content of /memories/notes/a.md with line numbers:\n     1\tone\n     2\ttwo\n     3\tthree", "view file text")
	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "view", "path" = "/memories/notes/a.md", "view_range" = list(2, -1))), "Here's the content of /memories/notes/a.md with line numbers:\n     2\ttwo\n     3\tthree", "view_range with -1")
	TEST_ASSERT_FALSE(works(list("command" = "view", "path" = "/memories/notes/a.md", "view_range" = list(9, 10))), "view_range past the end fails")
	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "view", "path" = "/memories/missing.md")), "The path /memories/missing.md does not exist. Please provide a valid path.", "missing path text")

	var/listing = run_memory_command(list("command" = "view", "path" = "/memories"))
	TEST_ASSERT(findtext(listing, "Here're the files and directories up to 2 levels deep in /memories, excluding hidden items and node_modules:\n"), "directory header")
	TEST_ASSERT(findtext(listing, "\t/memories/notes\n") || findtext(listing, "\t/memories/notes"), "directory listing has the folder")
	TEST_ASSERT(findtext(listing, "\t/memories/notes/a.md"), "directory listing has the file")

	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "str_replace", "path" = "/memories/notes/a.md", "old_str" = "two", "new_str" = "2")), "The memory file has been edited.", "str_replace text")
	TEST_ASSERT_EQUAL(store.read_file("/memories/notes/a.md"), "one\n2\nthree\n", "str_replace content")
	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "str_replace", "path" = "/memories/notes/a.md", "old_str" = "zzz", "new_str" = "")), "No replacement was performed, old_str `zzz` did not appear verbatim in /memories/notes/a.md.", "str_replace not found")
	run_memory_command(list("command" = "create", "path" = "/memories/notes/b.md", "file_text" = "x\nx\n"))
	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "str_replace", "path" = "/memories/notes/b.md", "old_str" = "x", "new_str" = "y")), "No replacement was performed. Multiple occurrences of old_str `x` in lines: 1, 2. Please ensure it is unique", "str_replace multiple")

	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "insert", "path" = "/memories/notes/a.md", "insert_line" = 1, "insert_text" = "inserted")), "The file /memories/notes/a.md has been edited.", "insert text")
	TEST_ASSERT_EQUAL(store.read_file("/memories/notes/a.md"), "one\ninserted\n2\nthree\n", "insert content")
	TEST_ASSERT(works(list("command" = "insert", "path" = "/memories/notes/a.md", "insert_line" = 99, "insert_text" = "x")), "insert past the end clamps to the end")
	TEST_ASSERT_EQUAL(store.read_file("/memories/notes/a.md"), "one\ninserted\n2\nthree\nx\n", "insert past the end goes last")
	TEST_ASSERT_FALSE(works(list("command" = "insert", "path" = "/memories/notes/a.md", "insert_line" = -1, "insert_text" = "x")), "insert before the start fails")

	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "rename", "old_path" = "/memories/notes/a.md", "new_path" = "/memories/notes/b.md")), "Error: The destination /memories/notes/b.md already exists", "rename onto existing")
	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "rename", "old_path" = "/memories/notes/a.md", "new_path" = "/memories/other/c.md")), "Successfully renamed /memories/notes/a.md to /memories/other/c.md", "rename file")
	TEST_ASSERT_FALSE(store.file_exists("/memories/notes/a.md"), "old file is gone after rename")
	TEST_ASSERT(store.file_exists("/memories/other/c.md"), "new file exists after rename")
	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "rename", "old_path" = "/memories/other", "new_path" = "/memories/moved")), "Successfully renamed /memories/other to /memories/moved", "rename directory")
	TEST_ASSERT(store.file_exists("/memories/moved/c.md"), "directory contents moved")
	TEST_ASSERT_FALSE(works(list("command" = "rename", "old_path" = "/memories", "new_path" = "/memories/x")), "renaming /memories fails")
	TEST_ASSERT_FALSE(works(list("command" = "rename", "old_path" = "/memories/moved", "new_path" = "/memories/moved/inner")), "moving a directory into itself fails")

	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "delete", "path" = "/memories/moved/c.md")), "Successfully deleted /memories/moved/c.md", "delete file")
	TEST_ASSERT_EQUAL(run_memory_command(list("command" = "delete", "path" = "/memories/notes")), "Successfully deleted /memories/notes", "delete directory")
	TEST_ASSERT_FALSE(works(list("command" = "delete", "path" = "/memories")), "deleting /memories fails")
	TEST_ASSERT_FALSE(works(list("command" = "delete", "path" = "/memories/")), "deleting /memories/ fails")

	TEST_ASSERT_FALSE(works(list("command" = "create", "path" = "/memories/../evil.md", "file_text" = "x")), "traversal create fails")
	TEST_ASSERT_FALSE(works(list("command" = "create", "path" = "/memories/a.md")), "create without file_text fails")
	TEST_ASSERT_FALSE(works(list("command" = "frobnicate", "path" = "/memories/a.md")), "unknown command fails")
	TEST_ASSERT_FALSE(works("not a list"), "non-list input fails")

/// Checks the size, count and total caps, and the wipe procs.
/datum/unit_test/ai_api_memory_caps
	/// Store in a temporary directory.
	var/datum/ai_api_memory_store/store

/datum/unit_test/ai_api_memory_caps/Destroy()
	fdel("[AI_API_MEMORY_TEST_ROOT]/")
	store = null
	return ..()

/datum/unit_test/ai_api_memory_caps/Run()
	fdel("[AI_API_MEMORY_TEST_ROOT]/")
	store = new /datum/ai_api_memory_store(AI_API_MEMORY_TEST_ROOT)

	var/big_text = ai_api_memory_test_filler(AI_API_MEMORY_MAX_FILE_CHARS + 1)
	TEST_ASSERT_FALSE(store.run_command(list("command" = "create", "path" = "/memories/big.md", "file_text" = big_text))[AI_API_MEMORY_RESULT_OK], "A file over the size cap is rejected.")
	var/fits_text = ai_api_memory_test_filler(AI_API_MEMORY_MAX_FILE_CHARS)
	TEST_ASSERT_TRUE(store.run_command(list("command" = "create", "path" = "/memories/fits.md", "file_text" = fits_text))[AI_API_MEMORY_RESULT_OK], "A file at the size cap is accepted.")
	TEST_ASSERT_FALSE(store.run_command(list("command" = "insert", "path" = "/memories/fits.md", "insert_line" = 0, "insert_text" = "x"))[AI_API_MEMORY_RESULT_OK], "An insert that pushes a file over the cap is rejected.")
	TEST_ASSERT_TRUE(store.run_command(list("command" = "create", "path" = "/memories/fits.md", "file_text" = "short"))[AI_API_MEMORY_RESULT_OK], "Overwriting an existing file is allowed.")

	store.wipe(TRUE)
	for(var/i in 1 to AI_API_MEMORY_MAX_FILES)
		TEST_ASSERT_TRUE(store.run_command(list("command" = "create", "path" = "/memories/f[i].md", "file_text" = "x"))[AI_API_MEMORY_RESULT_OK], "File [i] fits under the file cap.")
	TEST_ASSERT_FALSE(store.run_command(list("command" = "create", "path" = "/memories/one_too_many.md", "file_text" = "x"))[AI_API_MEMORY_RESULT_OK], "The file after the cap is rejected.")
	TEST_ASSERT_TRUE(store.run_command(list("command" = "create", "path" = "/memories/f1.md", "file_text" = "y"))[AI_API_MEMORY_RESULT_OK], "Overwriting at the file cap still works.")

	store.wipe(TRUE)
	var/files_for_total = round(AI_API_MEMORY_MAX_TOTAL_CHARS / AI_API_MEMORY_MAX_FILE_CHARS)
	for(var/i in 1 to files_for_total)
		store.run_command(list("command" = "create", "path" = "/memories/t[i].md", "file_text" = fits_text))
	TEST_ASSERT_FALSE(store.run_command(list("command" = "create", "path" = "/memories/over_total.md", "file_text" = fits_text))[AI_API_MEMORY_RESULT_OK], "A file that pushes the total over the cap is rejected.")

	store.wipe(TRUE)
	store.run_command(list("command" = "create", "path" = "/memories/round/scratch.md", "file_text" = "x"))
	store.run_command(list("command" = "create", "path" = "/memories/keep.md", "file_text" = "x"))
	TEST_ASSERT_EQUAL(store.wipe(FALSE), 1, "Wiping scratch counts one file.")
	TEST_ASSERT_FALSE(store.file_exists("/memories/round/scratch.md"), "Scratch file is gone.")
	TEST_ASSERT(store.file_exists("/memories/keep.md"), "Persistent file survives a scratch wipe.")
	TEST_ASSERT_EQUAL(store.wipe(TRUE), 1, "Wiping everything counts the remaining file.")
	TEST_ASSERT_FALSE(store.file_exists("/memories/keep.md"), "Persistent file is gone after a full wipe.")

#undef AI_API_MEMORY_TEST_ROOT
