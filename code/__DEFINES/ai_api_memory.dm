// Defines for the AI's persistent memory (Anthropic memory tool). See ai_api_memory_store.dm.

/// Real directory the memories live in. Gitignored through /data/**/*.
#define AI_API_MEMORY_ROOT_DIR "data/ai_api/memories"
/// The only root the model may use.
#define AI_API_MEMORY_VIRTUAL_ROOT "/memories"
/// Folder under the root that is wiped at round start.
#define AI_API_MEMORY_SCRATCH_VIRTUAL "/memories/round"

/// Longest accepted path, in characters.
#define AI_API_MEMORY_MAX_PATH_LENGTH 100
/// Most folder levels below /memories.
#define AI_API_MEMORY_MAX_FOLDER_DEPTH 2
/// Levels of folders shown when viewing a directory.
#define AI_API_MEMORY_LISTING_DEPTH 2
/// Longest file, in characters.
#define AI_API_MEMORY_MAX_FILE_CHARS 8192
/// Most files.
#define AI_API_MEMORY_MAX_FILES 100
/// Most characters over all files.
#define AI_API_MEMORY_MAX_TOTAL_CHARS 200000
/// View output is cut off at this many characters.
#define AI_API_MEMORY_VIEW_MAX_CHARS 16000
/// Characters of written content copied into the activity log.
#define AI_API_MEMORY_LOG_EXCERPT_CHARS 100
/// Added after a cut-off view.
#define AI_API_MEMORY_VIEW_TRUNCATED_NOTE "\[Output truncated. Use view_range to read the rest of the file.]"
/// Width of the line numbers in a file view.
#define AI_API_MEMORY_LINE_NUMBER_WIDTH 6
/// Bytes per kilobyte, for the sizes in a directory view.
#define AI_API_MEMORY_BYTES_PER_KB 1024
/// Most files named in the one-line summary of the memory.
#define AI_API_MEMORY_SUMMARY_MAX_FILES 15

/// The root every memory path starts with.
#define AI_API_MEMORY_ROOT_PATH "/memories"
/// The only characters allowed in a folder name or file name stem.
#define AI_API_MEMORY_NAME_CHARACTERS "abcdefghijklmnopqrstuvwxyz0123456789_-"
/// File extensions memory files may have.
#define AI_API_MEMORY_EXTENSIONS list("md", "txt")

/// Commands of the memory tool.
#define AI_API_MEMORY_COMMANDS list("view", "create", "str_replace", "insert", "delete", "rename")
/// Longest piece of model input repeated in a memory error message, in characters.
#define AI_API_MEMORY_ERROR_ECHO_LENGTH 60

// Indices into the list returned by ai_api_memory_parse_path()
#define AI_API_MEMORY_PATH_TEXT 1
#define AI_API_MEMORY_PATH_IS_FILE 2

// Indices into the list returned by memory commands
#define AI_API_MEMORY_RESULT_OK 1
#define AI_API_MEMORY_RESULT_TEXT 2
