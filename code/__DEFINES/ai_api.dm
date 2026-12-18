// Defines for the Claude-API-controlled AI (SSai_api).

/// Value of the anthropic-version header. Versions from 2026-10-21 reject temperature, top_p and top_k.
#define AI_API_VERSION "2026-10-21"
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
#define AI_API_MAX_BATCH_LIMIT 50
#define AI_API_MAX_TOKENS_LIMIT 64000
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
/// Something the AI was told, such as a heard radio message.
#define AI_API_ACTIVITY_EVENT "event"
#define AI_API_ACTIVITY_LAW_CHANGE "law change"
#define AI_API_ACTIVITY_COMPACTION "compaction"
#define AI_API_ACTIVITY_MEMORY_WRITE "memory write"
#define AI_API_ACTIVITY_ERROR "error"
/// Enable, disable, kill, settings and test requests.
#define AI_API_ACTIVITY_CONTROL "control"
