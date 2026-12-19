// Defines for the Claude-API-controlled AI (SSai_api).

/// Value of the anthropic-version header. Versions from 2026-10-21 reject temperature, top_p and top_k.
#define AI_API_VERSION "2026-10-21"
/// Sent in place of empty text, because the API rejects empty text blocks.
#define AI_API_EMPTY_TEXT "(empty)"
/// rust-g reports a 4xx response as an error whose text holds this, without the body.
#define AI_API_RUSTG_CLIENT_ERROR_TEXT "status code 4"
/// Lowest and highest HTTP status of a client error.
#define AI_API_HTTP_CLIENT_ERROR_MIN 400
#define AI_API_HTTP_CLIENT_ERROR_MAX 499
/// File in the round's log folder that holds the body of the last request the API rejected.
#define AI_API_REJECTED_REQUEST_FILE "ai_api_rejected_request.json"
/// Endpoint used when none is configured.
#define AI_API_DEFAULT_ENDPOINT "https://api.anthropic.com/v1/messages"
/// Model used when none is configured.
#define AI_API_DEFAULT_MODEL "claude-sonnet-5-5"

// Model ids
#define AI_API_MODEL_SONNET "claude-sonnet-5-5"
#define AI_API_MODEL_HAIKU "claude-haiku-5-5"
#define AI_API_MODEL_OPUS "claude-opus-5-5"
#define AI_API_MODEL_FABLE "claude-fable-5-2"

// Indices into the list returned by get_prices(). Prices are USD per million tokens.
#define AI_API_PRICE_INPUT 1
#define AI_API_PRICE_OUTPUT 2
#define AI_API_PRICE_CACHE_WRITE 3
#define AI_API_PRICE_CACHE_READ 4

/// Haiku 5.5 prompts with more than this many input + cache tokens use the long-prompt price list.
#define AI_API_HAIKU_LONG_PROMPT_TOKENS 100000
/// Number of tokens that a price is quoted per.
#define AI_API_TOKENS_PER_PRICE_UNIT 1000000

// Names accepted by set_setting()
#define AI_API_SETTING_MODEL "model"
#define AI_API_SETTING_ENDPOINT "endpoint"
#define AI_API_SETTING_POLL_INTERVAL "poll_interval"
#define AI_API_SETTING_MAX_BATCH "max_batch"
#define AI_API_SETTING_MAX_TOKENS "max_tokens"
#define AI_API_SETTING_MAX_CONCURRENT "max_concurrent"
#define AI_API_SETTING_COST_LIMIT "cost_limit"
#define AI_API_SETTING_PRICE_INPUT "price_input"
#define AI_API_SETTING_PRICE_OUTPUT "price_output"
#define AI_API_SETTING_PRICE_CACHE_WRITE "price_cache_write"
#define AI_API_SETTING_PRICE_CACHE_READ "price_cache_read"
#define AI_API_SETTING_SHOW_COST "show_cost"
#define AI_API_SETTING_CACHE_TTL "cache_ttl"

// Validation ranges for settings
#define AI_API_MIN_POLL_INTERVAL 5
#define AI_API_MAX_POLL_INTERVAL 600
#define AI_API_MAX_BATCH_LIMIT 100
#define AI_API_MAX_TOKENS_LIMIT 64000
/// Default max_tokens. Thinking tokens count toward it, so it must leave room for reasoning and then the tool call.
#define AI_API_DEFAULT_MAX_TOKENS 8000
/// Thinking setting of every turn and compaction request: adaptive, with the reasoning summary returned.
#define AI_API_THINKING_TYPE "adaptive"
#define AI_API_THINKING_DISPLAY "summarized"
#define AI_API_MAX_CONCURRENT_LIMIT 20
#define AI_API_MAX_PRICE 1000
#define AI_API_MAX_MODEL_LENGTH 80
#define AI_API_MAX_ENDPOINT_LENGTH 300
#define AI_API_MAX_KEY_LENGTH 300

// Request queue and rate limiting
/// Most requests that can wait to be sent. When full the oldest is dropped.
#define AI_API_MAX_QUEUE_LENGTH 20
/// First backoff after a 429 or 529, in seconds. Doubles on each consecutive failure.
#define AI_API_BACKOFF_BASE_SECONDS 5
/// Longest backoff, in seconds.
#define AI_API_BACKOFF_MAX_SECONDS 120
/// Extra time on top of the configured timeout before we give up on rust-g itself, in seconds.
#define AI_API_TIMEOUT_GRACE_SECONDS 5

// HTTP status codes we react to
#define AI_API_HTTP_OK_MIN 200
#define AI_API_HTTP_OK_MAX 299
#define AI_API_HTTP_UNAUTHORIZED 401
#define AI_API_HTTP_FORBIDDEN 403
#define AI_API_HTTP_RATE_LIMITED 429
#define AI_API_HTTP_OVERLOADED 529

/// Text used in place of the key if it ever ends up in a string we are about to show.
#define AI_API_REDACTED "\[redacted]"

// Prompt cache lifetimes
#define AI_API_CACHE_TTL_5M "5m"
#define AI_API_CACHE_TTL_1H "1h"
/// A 1 hour cache write costs this many times the base input price.
#define AI_API_CACHE_1H_WRITE_MULTIPLIER 2

/// Beta header value for server-side context compaction.
#define AI_API_BETA_COMPACTION "compact-2026-09-04"

// Activity log
/// Most entries the activity log keeps. When full the oldest is dropped.
#define AI_API_ACTIVITY_LOG_CAP 1000
/// Longest text of one entry, in characters. Longer text is cut off.
#define AI_API_ACTIVITY_MAX_TEXT 2000
/// Entries shown by default when viewing the log.
#define AI_API_ACTIVITY_DEFAULT_VIEW 200
/// Most entries the viewer can be asked for.
#define AI_API_ACTIVITY_MAX_VIEW 1000
/// Source used for entries that do not come from a brain, such as control changes without a user.
#define AI_API_ACTIVITY_SOURCE_SYSTEM "system"

// Activity entry kinds
/// The model called a tool.
#define AI_API_ACTIVITY_TOOL_CALL "tool call"
/// Radio, holopad or announcement speech.
#define AI_API_ACTIVITY_SAY "say"
/// Text the model wrote without calling a tool.
#define AI_API_ACTIVITY_MODEL_TEXT "model text"
/// What a tool returned to the model, capped, so the log shows why a tool refused.
#define AI_API_ACTIVITY_TOOL_RESULT "tool result"
/// A summary of the reasoning the model did before answering. Only ever shown in the activity log.
#define AI_API_ACTIVITY_THINKING "thinking"
/// Something the AI was told, such as a heard radio message.
#define AI_API_ACTIVITY_EVENT "event"
#define AI_API_ACTIVITY_LAW_CHANGE "law change"
#define AI_API_ACTIVITY_COMPACTION "compaction"
#define AI_API_ACTIVITY_MEMORY_WRITE "memory write"
#define AI_API_ACTIVITY_ERROR "error"
/// Enable, disable, kill, settings and test requests.
#define AI_API_ACTIVITY_CONTROL "control"
/// Token use and cost of a response, including prompt cache reads and writes.
#define AI_API_ACTIVITY_USAGE "usage"

// Brain events
#define AI_API_EVENT_RADIO "radio"
#define AI_API_EVENT_SPEECH "speech"
#define AI_API_EVENT_LAW_CHANGE "law_change"
#define AI_API_EVENT_SYSTEM "system"
#define AI_API_EVENT_REMINDER "reminder"
#define AI_API_EVENT_BORG_REPORT "borg_report"
/// A task the cyborg controller was running has finished: a move arrived, an item was used, or it gave up.
#define AI_API_EVENT_TOOL_DONE "task"
/// A reply from a mentor or admin to one of the AI's help tickets. Out-of-character guidance from server staff.
#define AI_API_EVENT_STAFF "staff"
/// The brain's own body took damage.
#define AI_API_EVENT_DAMAGE "damage"
/// A crew member died (per suit sensors) or left the crew manifest. Reported once per person.
#define AI_API_EVENT_CREW "crew"
/// Most events a brain keeps waiting. When full the oldest is dropped.
#define AI_API_MAX_EVENTS 100

// Brain turns
/// Config default for the most tool-use round trips in one run of requests (a turn). The cost limit is the real safety net.
#define AI_API_DEFAULT_MAX_TOOL_ITERATIONS 80
/// Highest value the tool iteration limit can be configured to.
#define AI_API_MAX_TOOL_ITERATIONS_LIMIT 1000
/// Consecutive failed requests before a brain pauses itself.
#define AI_API_MAX_CONSECUTIVE_FAILURES 3
/// How long a paused brain stays paused, in seconds.
#define AI_API_PAUSE_SECONDS 300
/// Longest tool result text sent back to the model, in characters.
#define AI_API_MAX_TOOL_RESULT_LENGTH 8000
/// Longest tool input recorded in the activity log, in characters.
#define AI_API_MAX_LOGGED_INPUT 300
/// Longest tool result recorded in the activity log, in characters.
#define AI_API_MAX_LOGGED_RESULT 400
/// Longest usage line appended to a failed tool result, in characters.
#define AI_API_USAGE_LINE_MAX_LENGTH 300
/// Most characters of one thinking summary written to the activity log.
#define AI_API_MAX_LOGGED_THINKING 1500

// Stop reasons the brain reacts to
#define AI_API_STOP_END_TURN "end_turn"
#define AI_API_STOP_TOOL_USE "tool_use"
#define AI_API_STOP_MAX_TOKENS "max_tokens"
#define AI_API_STOP_REFUSAL "refusal"
#define AI_API_STOP_PAUSE_TURN "pause_turn"
#define AI_API_STOP_COMPACTION "compaction"

// Compaction
/// Config default for the token count above which the brain compacts its history.
#define AI_API_DEFAULT_COMPACT_THRESHOLD 40000
#define AI_API_SETTING_COMPACT_THRESHOLD "compact_threshold"
#define AI_API_MAX_COMPACT_THRESHOLD 1000000
/// max_tokens for a compaction request. The summary needs room.
#define AI_API_COMPACTION_MAX_TOKENS 16000
/// Replaces the API's own summarisation prompt.
#define AI_API_COMPACTION_INSTRUCTIONS "Summarize this conversation of a space station AI so it can continue from the summary alone. \
	Keep: orders given by the crew and who gave them; ongoing tasks and promises made; cyborg assignments and their behaviour modes; \
	threats and suspects; who is human or crew according to the laws; important events and their station times. \
	Do not restate laws; they are provided fresh with every request. Do not call tools. Respond with the summary text only."

// Built-in tools
#define AI_API_MAX_REMINDERS 5
#define AI_API_MIN_REMINDER_SECONDS 10
#define AI_API_MAX_REMINDER_SECONDS 1800
#define AI_API_MAX_REMINDER_NOTE_LENGTH 300

// Malfunction (malf AI) tools
/// Returned by every malf tool when the AI is not a malfunctioning AI.
#define AI_API_MALF_NOT_MALF_ERROR "You are not a malfunctioning AI."
/// Longest module, ability or area name accepted from the model.
#define AI_API_MALF_MAX_NAME_LENGTH 80
/// Most modules listed by one malf_list_modules call.
#define AI_API_MALF_MAX_LISTED_MODULES 40
/// Longest module description shown in the module list, in characters.
#define AI_API_MALF_MAX_DESCRIPTION_LENGTH 200
/// Radius around the camera eye in which ability targets are searched. Matches the default player view.
#define AI_API_MALF_TARGET_RANGE 7
/// Most names listed when a name is ambiguous or unknown.
#define AI_API_MALF_MAX_SUGGESTIONS 8
/// Longest antagonist section in the trailing context, in characters.
#define AI_API_MALF_MAX_CONTEXT_LENGTH 2500

// Skill library
/// Directory the skill files are read from.
#define AI_API_SKILL_DIRECTORY "strings/ai_api/skills/"
/// Extension of a skill file.
#define AI_API_SKILL_EXTENSION ".md"
/// Line that ends the header of a skill file.
#define AI_API_SKILL_HEADER_END "\n---\n"
/// Longest body returned by read_skill, in characters. Longer text is cut off.
#define AI_API_SKILL_MAX_RESULT 12000
/// Longest description of a skill, in characters. It is shown in the skill index.
#define AI_API_SKILL_MAX_DESCRIPTION 200

// Out-of-character game reference lookups (knowledge/reference)
#define AI_API_GAME_CATEGORY_ITEM "item"
#define AI_API_GAME_CATEGORY_MACHINE "machine"
#define AI_API_GAME_CATEGORY_STRUCTURE "structure"
#define AI_API_GAME_CATEGORY_MOB "mob"
#define AI_API_GAME_CATEGORY_REAGENT "reagent"
#define AI_API_GAME_CATEGORY_REACTION "chemical_reaction"
#define AI_API_GAME_CATEGORY_JOB "job"
#define AI_API_GAME_CATEGORY_AREA "area"
#define AI_API_GAME_CATEGORY_DESIGN "research_design"
#define AI_API_GAME_CATEGORY_RECIPE "crafting_recipe"
#define AI_API_GAME_CATEGORY_AI_MODULE "ai_module"
/// Every category the reference tools know, in the order they are searched.
#define AI_API_GAME_CATEGORIES list(AI_API_GAME_CATEGORY_ITEM, AI_API_GAME_CATEGORY_MACHINE, AI_API_GAME_CATEGORY_STRUCTURE, \
	AI_API_GAME_CATEGORY_MOB, AI_API_GAME_CATEGORY_REAGENT, AI_API_GAME_CATEGORY_REACTION, AI_API_GAME_CATEGORY_JOB, \
	AI_API_GAME_CATEGORY_AREA, AI_API_GAME_CATEGORY_DESIGN, AI_API_GAME_CATEGORY_RECIPE, AI_API_GAME_CATEGORY_AI_MODULE)
/// Shortest search query accepted, in characters.
#define AI_API_GAME_MIN_QUERY_LENGTH 2
/// Longest search query or typepath accepted, in characters.
#define AI_API_GAME_MAX_QUERY_LENGTH 150
#define AI_API_GAME_DEFAULT_SEARCH_LIMIT 10
#define AI_API_GAME_MAX_SEARCH_LIMIT 25
#define AI_API_GAME_DEFAULT_SUBTYPE_LIMIT 20
#define AI_API_GAME_MAX_SUBTYPE_LIMIT 50
/// Longest description in a search result line, in characters.
#define AI_API_GAME_SUMMARY_LENGTH 90
/// Longest description in get_game_data output, in characters.
#define AI_API_GAME_DESCRIPTION_LENGTH 400
/// Most entries of any one list (materials, requirements, reactions) get_game_data prints.
#define AI_API_GAME_MAX_LIST_ENTRIES 10

// Awareness tools (cameras, look, crew, station status)
/// Longest area filter, area name or camera id accepted from the model.
#define AI_API_AWARE_MAX_QUERY_LENGTH 80
/// Cameras listed by camera_list before it asks for an area filter.
#define AI_API_AWARE_MAX_CAMERAS 60
/// Candidate names shown in an ambiguous or unknown name error.
#define AI_API_AWARE_MAX_CANDIDATES 10
/// Distance given to a camera on another level than the eye, so it is chosen last.
#define AI_API_AWARE_FAR_DISTANCE 1000
/// Farthest distance look and examine can reach from the eye. A camera view is about 7 tiles each way.
#define AI_API_AWARE_LOOK_MAX_RANGE 7
/// Default look range.
#define AI_API_AWARE_LOOK_DEFAULT_RANGE 5
/// Mobs listed by look.
#define AI_API_AWARE_MAX_LOOK_MOBS 15
/// Objects listed by look.
#define AI_API_AWARE_MAX_LOOK_OBJECTS 15
/// Characters of examine text returned.
#define AI_API_AWARE_MAX_EXAMINE_LENGTH 1200
/// Crew listed by crew_manifest and crew_monitor.
#define AI_API_AWARE_MAX_CREW 60
/// Areas named per alarm type in station_status.
#define AI_API_AWARE_MAX_ALARM_AREAS 8
/// Share of max health lost, over which a mob looks hurt.
#define AI_API_AWARE_HURT_FRACTION 0.25
/// Share of max health lost, over which a mob looks badly hurt.
#define AI_API_AWARE_BADLY_HURT_FRACTION 0.6
/// Farthest distance search_view can reach from the eye. Wider than look, because a query filters out the clutter.
#define AI_API_AWARE_SEARCH_MAX_RANGE 15
/// Default search_view range.
#define AI_API_AWARE_SEARCH_DEFAULT_RANGE 10
/// Matches listed by search_view.
#define AI_API_AWARE_SEARCH_MAX_RESULTS 30
#define AI_API_AWARE_SEARCH_KIND_ANY "any"
#define AI_API_AWARE_SEARCH_KIND_CREATURE "creature"
#define AI_API_AWARE_SEARCH_KIND_ITEM "item"
#define AI_API_AWARE_SEARCH_KIND_MACHINE "machine"
#define AI_API_AWARE_SEARCH_KIND_DOOR "door"
#define AI_API_AWARE_SEARCH_KIND_STRUCTURE "structure"
/// The kinds search_view can filter by.
#define AI_API_AWARE_SEARCH_KINDS list(AI_API_AWARE_SEARCH_KIND_ANY, AI_API_AWARE_SEARCH_KIND_CREATURE, AI_API_AWARE_SEARCH_KIND_ITEM, AI_API_AWARE_SEARCH_KIND_MACHINE, AI_API_AWARE_SEARCH_KIND_DOOR, AI_API_AWARE_SEARCH_KIND_STRUCTURE)

// Help tickets (silicon/tickets). Not real /datum/help_ticket tickets: the AI has no client, see ai_api_ticket.dm.
#define AI_API_TICKET_MENTOR "mentor"
#define AI_API_TICKET_ADMIN "admin"
#define AI_API_TICKET_KIND_REPORT "report_player"
#define AI_API_TICKET_KIND_BUG "bug_stuck"
#define AI_API_TICKET_KIND_OTHER "other"
/// Reasons an admin help ticket can be opened for.
#define AI_API_TICKET_KINDS list(AI_API_TICKET_KIND_REPORT, AI_API_TICKET_KIND_BUG, AI_API_TICKET_KIND_OTHER)
#define AI_API_TICKET_STATE_OPEN "open"
#define AI_API_TICKET_STATE_ANSWERED "answered"
#define AI_API_TICKET_STATE_EXPIRED "expired"
/// Longest ticket question or message, in characters.
#define AI_API_TICKET_MAX_LENGTH 600
/// Time the AI must wait after opening any ticket before it can open another.
#define AI_API_TICKET_COOLDOWN (5 MINUTES)
/// An unanswered ticket is given up on after this long, so the AI is never blocked for good.
#define AI_API_TICKET_EXPIRY (30 MINUTES)
/// Most tickets remembered. The oldest are forgotten first.
#define AI_API_TICKET_MAX_STORED 100
/// Characters of a ticket shown in a list.
#define AI_API_TICKET_PREVIEW_LENGTH 80

// Bot control tools (silicon/bots)
/// Bots listed by bot_list.
#define AI_API_BOT_MAX_LISTED 40
/// Longest bot id, command or destination accepted from the model.
#define AI_API_BOT_MAX_QUERY_LENGTH 80
#define AI_API_BOT_COMMAND_SUMMON "summon"
#define AI_API_BOT_COMMAND_GO_HOME "go_home"
#define AI_API_BOT_COMMAND_PATROL_ON "patrol_on"
#define AI_API_BOT_COMMAND_PATROL_OFF "patrol_off"
#define AI_API_BOT_COMMAND_STOP "stop"
#define AI_API_BOT_COMMAND_TURN_ON "turn_on"
#define AI_API_BOT_COMMAND_TURN_OFF "turn_off"
/// Commands bot_command accepts.
#define AI_API_BOT_COMMANDS list(AI_API_BOT_COMMAND_SUMMON, AI_API_BOT_COMMAND_GO_HOME, AI_API_BOT_COMMAND_PATROL_ON, AI_API_BOT_COMMAND_PATROL_OFF, AI_API_BOT_COMMAND_STOP, AI_API_BOT_COMMAND_TURN_ON, AI_API_BOT_COMMAND_TURN_OFF)
/// Destination keyword for the turf under the AI's eye.
#define AI_API_BOT_DEST_CAMERA "camera"

// Saved references: large tool output the model searches and reads in parts
/// How long a saved reference is kept.
#define AI_API_REFERENCE_LIFETIME (5 MINUTES)
/// References kept per brain. Storing another drops the oldest.
#define AI_API_REFERENCE_MAX_STORED 5
/// Lines kept in one reference.
#define AI_API_REFERENCE_MAX_LINES 5000
/// Characters of one line shown by search_reference and read_reference.
#define AI_API_REFERENCE_LINE_LENGTH 300
/// Matching lines listed by search_reference.
#define AI_API_REFERENCE_MAX_MATCHES 40
/// Lines one read_reference call returns.
#define AI_API_REFERENCE_MAX_READ_LINES 100
/// Longest reference id accepted from the model.
#define AI_API_REFERENCE_MAX_ID_LENGTH 16
/// Longest search query accepted from the model.
#define AI_API_REFERENCE_MAX_QUERY_LENGTH 100

// Compaction backoff
/// Finished turns to wait after a failed compaction before trying again.
#define AI_API_COMPACTION_RETRY_TURNS 3

// Game chat given to the model (see ai_api_brain_feedback.dm)
/// Chat the game sent to the mob outside a tool call, delivered with the next request.
#define AI_API_EVENT_FEEDBACK "feedback"
/// Most chat lines kept per buffer.
#define AI_API_FEEDBACK_MAX_LINES 15
/// Most characters kept per buffer.
#define AI_API_FEEDBACK_MAX_CHARS 1500
/// Longest single chat line kept, in characters.
#define AI_API_FEEDBACK_MAX_LINE_LENGTH 400

// Effort (output_config.effort). Held constant for a brain's whole life, because changing it invalidates the prompt cache.
/// Effort levels the API accepts.
#define AI_API_EFFORT_LEVELS list("low", "medium", "high", "xhigh", "max")
/// Config default effort of the AI brain.
#define AI_API_DEFAULT_AI_EFFORT "medium"
/// Config default effort of cyborg brains. Cyborgs do short, simple tool work.
#define AI_API_DEFAULT_CYBORG_EFFORT "low"

/// Percent scale for the cache hit rate.
#define AI_API_PERCENT 100
