GENERAL_PROTECT_DATUM(/datum/ai_api_pricing)

/**
 * Model names and prices.
 *
 * Built-in prices are USD per million tokens, from Anthropic's pricing documentation. Any non-zero override
 * replaces the table value for that price, whatever the model.
 */
/datum/ai_api_pricing
	/// Overrides, indexed by AI_API_PRICE_*. 0 means use the table.
	var/list/overrides = list(0, 0, 0, 0)
	/// Cache lifetime in use, which decides how cache writes are priced when the usage is not split by lifetime.
	var/cache_ttl = AI_API_CACHE_TTL_5M
	/// Set once we have warned about an unknown model, so the warning is not repeated.
	var/warned_unknown_model = FALSE

/// Returns the in-game name for a model id, or the id itself if unknown.
/datum/ai_api_pricing/proc/get_display_name(model_id)
	var/static/list/names = list(
		AI_API_MODEL_SONNET = "Claude Sonnet 5.5",
		AI_API_MODEL_HAIKU = "Claude Haiku 5.5",
		AI_API_MODEL_OPUS = "Claude Opus 5.5",
		AI_API_MODEL_FABLE = "Claude Fable 5.2",
	)
	return names[model_id] || model_id

/// Built-in price lists, indexed by model id then AI_API_PRICE_*.
/datum/ai_api_pricing/proc/get_table()
	var/static/list/table = list(
		AI_API_MODEL_SONNET = list(2, 10, 2.5, 0.1),
		AI_API_MODEL_HAIKU = list(0.1, 0.5, 0.125, 0.01),
		AI_API_MODEL_OPUS = list(4, 20, 5, 0.2),
		AI_API_MODEL_FABLE = list(8, 40, 10, 0.2),
	)
	return table

/// Haiku 5.5 prompts over AI_API_HAIKU_LONG_PROMPT_TOKENS cost more.
/datum/ai_api_pricing/proc/get_long_prompt_haiku_prices()
	return list(0.5, 2.5, 0.625, 0.05)

/// Returns list(input, output, cache_write, cache_read) in USD per million tokens, for a prompt of prompt_tokens.
/datum/ai_api_pricing/proc/get_prices(model_id, prompt_tokens = 0)
	var/list/prices
	if(model_id == AI_API_MODEL_HAIKU && prompt_tokens > AI_API_HAIKU_LONG_PROMPT_TOKENS)
		prices = get_long_prompt_haiku_prices()
	else
		prices = get_table()[model_id]
	if(!prices)
		prices = get_table()[AI_API_MODEL_SONNET]
		warn_unknown_model(model_id)
	prices = prices.Copy()
	for(var/index in 1 to length(overrides))
		if(overrides[index] > 0)
			prices[index] = overrides[index]
	return prices

/// Logs once that a model has no known prices.
/datum/ai_api_pricing/proc/warn_unknown_model(model_id)
	if(warned_unknown_model)
		return
	warned_unknown_model = TRUE
	log_game("AI API: no built-in prices for model [model_id], using Sonnet 5.5 prices. Set price overrides to correct this.")

/// Returns the cost in USD of one usage entry. Any field may be missing.
/datum/ai_api_pricing/proc/calculate_entry_cost(model_id, list/usage)
	if(!islist(usage))
		return 0
	var/input_tokens = get_token_count(usage, "input_tokens")
	var/output_tokens = get_token_count(usage, "output_tokens")
	var/cache_read_tokens = get_token_count(usage, "cache_read_input_tokens")
	var/list/cache_writes = get_cache_write_tokens(usage)
	var/cache_write_5m = cache_writes[AI_API_CACHE_TTL_5M]
	var/cache_write_1h = cache_writes[AI_API_CACHE_TTL_1H]
	// The API's input_tokens excludes cache tokens, so the prompt size is the sum.
	var/list/prices = get_prices(model_id, input_tokens + cache_write_5m + cache_write_1h + cache_read_tokens)
	var/total = input_tokens * prices[AI_API_PRICE_INPUT]
	total += output_tokens * prices[AI_API_PRICE_OUTPUT]
	total += cache_write_5m * prices[AI_API_PRICE_CACHE_WRITE]
	total += cache_write_1h * prices[AI_API_PRICE_INPUT] * AI_API_CACHE_1H_WRITE_MULTIPLIER
	total += cache_read_tokens * prices[AI_API_PRICE_CACHE_READ]
	return total / AI_API_TOKENS_PER_PRICE_UNIT

/// Returns list("5m" = tokens, "1h" = tokens) of cache writes. Uses the API's split when present, else assumes the configured TTL.
/datum/ai_api_pricing/proc/get_cache_write_tokens(list/usage)
	var/list/split = usage["cache_creation"]
	if(islist(split))
		return list(
			AI_API_CACHE_TTL_5M = get_token_count(split, "ephemeral_5m_input_tokens"),
			AI_API_CACHE_TTL_1H = get_token_count(split, "ephemeral_1h_input_tokens"),
		)
	var/total_written = get_token_count(usage, "cache_creation_input_tokens")
	return list(
		AI_API_CACHE_TTL_5M = (cache_ttl == AI_API_CACHE_TTL_1H) ? 0 : total_written,
		AI_API_CACHE_TTL_1H = (cache_ttl == AI_API_CACHE_TTL_1H) ? total_written : 0,
	)

/// Reads a non-negative token count from a usage object, tolerating missing or non-numeric fields.
/datum/ai_api_pricing/proc/get_token_count(list/usage, field)
	var/value = usage[field]
	if(!isnum(value))
		return 0
	return max(0, value)

/// Returns the usage entries to price: the iterations list if present (compaction responses report their real usage there), else the usage itself.
/datum/ai_api_pricing/proc/get_usage_entries(list/usage)
	if(!islist(usage))
		return list()
	var/list/iterations = usage["iterations"]
	if(islist(iterations) && length(iterations))
		return iterations
	return list(usage)

/// Returns the cost in USD of a response's usage object, summing iterations if there are any.
/datum/ai_api_pricing/proc/calculate_cost(model_id, list/usage)
	. = 0
	for(var/list/entry in get_usage_entries(usage))
		. += calculate_entry_cost(model_id, entry)

/// Returns the total of one token field across all usage entries.
/datum/ai_api_pricing/proc/count_tokens(list/usage, field)
	. = 0
	for(var/list/entry in get_usage_entries(usage))
		. += get_token_count(entry, field)

/// Returns every input token a response sent: uncached, cache read and cache write.
/datum/ai_api_pricing/proc/count_all_input_tokens(list/usage)
	return count_tokens(usage, "input_tokens") + count_tokens(usage, "cache_read_input_tokens") + count_tokens(usage, "cache_creation_input_tokens")

/// Returns the share of a response's input tokens that came from the prompt cache, in percent: cache read / (input + cache read + cache write).
/datum/ai_api_pricing/proc/get_cache_hit_percent(list/usage)
	var/cache_read = count_tokens(usage, "cache_read_input_tokens")
	var/total_input = count_tokens(usage, "input_tokens") + cache_read + count_tokens(usage, "cache_creation_input_tokens")
	if(!total_input)
		return 0
	return round(AI_API_PERCENT * cache_read / total_input)
