/// Master switch. The subsystem still does nothing without a key.
/datum/config_entry/flag/ai_api_enabled
	protection = CONFIG_ENTRY_LOCKED

/// Anthropic API key. Put it in config/dev_overrides.txt or a private config, never in a committed file.
/datum/config_entry/string/ai_api_key
	protection = CONFIG_ENTRY_HIDDEN | CONFIG_ENTRY_LOCKED

/// Ckey of the person paying for the API. They get the control verbs and the kill switch.
/datum/config_entry/string/ai_api_owner
	protection = CONFIG_ENTRY_LOCKED

/datum/config_entry/string/ai_api_owner/ValidateAndSet(str_val)
	. = ..()
	if(.)
		config_entry_value = ckey(config_entry_value)

/datum/config_entry/string/ai_api_endpoint
	config_entry_value = AI_API_DEFAULT_ENDPOINT
	protection = CONFIG_ENTRY_LOCKED

/datum/config_entry/string/ai_api_model
	config_entry_value = AI_API_DEFAULT_MODEL
	protection = CONFIG_ENTRY_LOCKED

/// Model used by Claude-controlled cyborgs. A cheaper model than the AI's keeps the cost of many cyborgs down.
/datum/config_entry/string/ai_api_cyborg_model
	config_entry_value = AI_API_MODEL_HAIKU
	protection = CONFIG_ENTRY_LOCKED

/// Minimum time between request starts, in deciseconds.
/datum/config_entry/number/ai_api_poll_interval
	config_entry_value = 10
	min_val = AI_API_MIN_POLL_INTERVAL
	max_val = AI_API_MAX_POLL_INTERVAL
	protection = CONFIG_ENTRY_LOCKED

/// How many queued events are combined into one request.
/datum/config_entry/number/ai_api_max_batch
	config_entry_value = 30
	min_val = 1
	max_val = AI_API_MAX_BATCH_LIMIT
	protection = CONFIG_ENTRY_LOCKED

/datum/config_entry/number/ai_api_max_tokens
	config_entry_value = AI_API_DEFAULT_MAX_TOKENS
	min_val = 1
	max_val = AI_API_MAX_TOKENS_LIMIT
	protection = CONFIG_ENTRY_LOCKED

/// Most requests in flight at once.
/datum/config_entry/number/ai_api_max_concurrent
	config_entry_value = 3
	min_val = 1
	max_val = AI_API_MAX_CONCURRENT_LIMIT
	protection = CONFIG_ENTRY_LOCKED

/// Seconds before a request is abandoned.
/datum/config_entry/number/ai_api_request_timeout
	config_entry_value = 60
	min_val = 1
	protection = CONFIG_ENTRY_LOCKED

/// USD. When the total reaches this the system shuts itself off. 0 disables the limit.
/datum/config_entry/number/ai_api_cost_limit
	config_entry_value = 0
	integer = FALSE
	min_val = 0
	protection = CONFIG_ENTRY_LOCKED

// Price overrides, USD per million tokens. 0 means use the built-in table.
/datum/config_entry/number/ai_api_price_input
	config_entry_value = 0
	integer = FALSE
	min_val = 0
	max_val = AI_API_MAX_PRICE
	protection = CONFIG_ENTRY_LOCKED

/datum/config_entry/number/ai_api_price_output
	config_entry_value = 0
	integer = FALSE
	min_val = 0
	max_val = AI_API_MAX_PRICE
	protection = CONFIG_ENTRY_LOCKED

/datum/config_entry/number/ai_api_price_cache_write
	config_entry_value = 0
	integer = FALSE
	min_val = 0
	max_val = AI_API_MAX_PRICE
	protection = CONFIG_ENTRY_LOCKED

/datum/config_entry/number/ai_api_price_cache_read
	config_entry_value = 0
	integer = FALSE
	min_val = 0
	max_val = AI_API_MAX_PRICE
	protection = CONFIG_ENTRY_LOCKED

/// Prompt cache lifetime, "5m" or "1h".
/datum/config_entry/string/ai_api_cache_ttl
	config_entry_value = AI_API_CACHE_TTL_5M
	protection = CONFIG_ENTRY_LOCKED

/datum/config_entry/string/ai_api_cache_ttl/ValidateAndSet(str_val)
	if(!(trim(str_val) in list(AI_API_CACHE_TTL_5M, AI_API_CACHE_TTL_1H)))
		return FALSE
	return ..()

/// The brain compacts its history when a response's total token count passes this.
/datum/config_entry/number/ai_api_compact_threshold
	config_entry_value = AI_API_DEFAULT_COMPACT_THRESHOLD
	min_val = 1000
	max_val = AI_API_MAX_COMPACT_THRESHOLD
	protection = CONFIG_ENTRY_LOCKED

/// Most tool-use round trips in one run of requests. At the limit the model is told to wrap up and gets one last request.
/datum/config_entry/number/ai_api_max_tool_iterations
	config_entry_value = AI_API_DEFAULT_MAX_TOOL_ITERATIONS
	min_val = 1
	max_val = AI_API_MAX_TOOL_ITERATIONS_LIMIT
	protection = CONFIG_ENTRY_LOCKED

/// Effort of the AI brain: low, medium, high, xhigh or max.
/datum/config_entry/string/ai_api_effort
	config_entry_value = AI_API_DEFAULT_AI_EFFORT
	protection = CONFIG_ENTRY_LOCKED

/datum/config_entry/string/ai_api_effort/ValidateAndSet(str_val)
	if(!(LOWER_TEXT(trim(str_val)) in AI_API_EFFORT_LEVELS))
		return FALSE
	return ..()

/// Effort of cyborg brains: low, medium, high, xhigh or max.
/datum/config_entry/string/ai_api_cyborg_effort
	config_entry_value = AI_API_DEFAULT_CYBORG_EFFORT
	protection = CONFIG_ENTRY_LOCKED

/datum/config_entry/string/ai_api_cyborg_effort/ValidateAndSet(str_val)
	if(!(LOWER_TEXT(trim(str_val)) in AI_API_EFFORT_LEVELS))
		return FALSE
	return ..()
