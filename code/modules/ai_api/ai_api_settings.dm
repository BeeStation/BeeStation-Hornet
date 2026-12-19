// Runtime settings changes by the key owner.

/**
 * Changes one runtime setting. Owner only. setting is an AI_API_SETTING_* define.
 * Returns null on success or an error string. Nothing is persisted.
 */
/datum/controller/subsystem/ai_api/proc/set_setting(client/user, setting, value)
	if(IsAdminAdvancedProcCall())
		return "Not permitted."
	if(!is_owner(user))
		return "Only the API key owner can change AI API settings."
	var/error = apply_setting(setting, value)
	if(error)
		return error
	var/message = "[key_name(user)] changed the AI API setting [setting] to [copytext("[value]", 1, AI_API_MAX_ENDPOINT_LENGTH)]."
	log_activity(AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_CONTROL, message)
	message_admins(message)
	return null

/// Validates and applies a setting. Returns null or an error string.
/datum/controller/subsystem/ai_api/proc/apply_setting(setting, value)
	if(IsAdminAdvancedProcCall())
		return "Not permitted."
	switch(setting)
		if(AI_API_SETTING_MODEL)
			return set_model(value)
		if(AI_API_SETTING_CYBORG_MODEL)
			return set_cyborg_model(value)
		if(AI_API_SETTING_ENDPOINT)
			return set_endpoint(value)
		if(AI_API_SETTING_CACHE_TTL)
			return set_cache_ttl(value)
		if(AI_API_SETTING_SHOW_COST)
			show_cost_to_owner = !!to_boolean(value)
			return null
		if(AI_API_SETTING_POLL_INTERVAL)
			. = set_number(NAMEOF(src, poll_interval), value, AI_API_MIN_POLL_INTERVAL, AI_API_MAX_POLL_INTERVAL, TRUE)
			wait = poll_interval
			return
		if(AI_API_SETTING_MAX_BATCH)
			return set_number(NAMEOF(src, max_batch), value, 1, AI_API_MAX_BATCH_LIMIT, TRUE)
		if(AI_API_SETTING_MAX_TOKENS)
			return set_number(NAMEOF(src, max_tokens), value, 1, AI_API_MAX_TOKENS_LIMIT, TRUE)
		if(AI_API_SETTING_COMPACT_THRESHOLD)
			return set_number(NAMEOF(src, compact_threshold), value, 1000, AI_API_MAX_COMPACT_THRESHOLD, TRUE)
		if(AI_API_SETTING_MAX_CONCURRENT)
			return set_number(NAMEOF(src, max_concurrent), value, 1, AI_API_MAX_CONCURRENT_LIMIT, TRUE)
		if(AI_API_SETTING_COST_LIMIT)
			return set_number(NAMEOF(src, cost_limit), value, 0, INFINITY, FALSE)
		if(AI_API_SETTING_PRICE_INPUT)
			return set_price_override(AI_API_PRICE_INPUT, value)
		if(AI_API_SETTING_PRICE_OUTPUT)
			return set_price_override(AI_API_PRICE_OUTPUT, value)
		if(AI_API_SETTING_PRICE_CACHE_WRITE)
			return set_price_override(AI_API_PRICE_CACHE_WRITE, value)
		if(AI_API_SETTING_PRICE_CACHE_READ)
			return set_price_override(AI_API_PRICE_CACHE_READ, value)
	return "Unknown setting."

/// Returns the value as a number, or null if it is not a number in range. Accepts numbers and numeric text.
/datum/controller/subsystem/ai_api/proc/parse_number(value, min_value, max_value, integer)
	if(istext(value))
		value = text2num(trim(value))
	if(!isnum(value) || value < min_value || value > max_value)
		return null
	return integer ? round(value) : value

/// Treats numbers and the text "1"/"0" as booleans.
/datum/controller/subsystem/ai_api/proc/to_boolean(value)
	return istext(value) ? text2num(value) : value

/// Sets one of our own numeric vars, named by NAMEOF, after a range check. Returns null or an error string.
/datum/controller/subsystem/ai_api/proc/set_number(var_name, value, min_value, max_value, integer)
	if(IsAdminAdvancedProcCall())
		return "Not permitted."
	var/number = parse_number(value, min_value, max_value, integer)
	if(isnull(number))
		return "[var_name] must be a [integer ? "whole " : ""]number from [min_value] to [max_value]."
	vars[var_name] = number
	return null

/// Sets a price override, in USD per million tokens. 0 goes back to the built-in price.
/datum/controller/subsystem/ai_api/proc/set_price_override(price_index, value)
	if(IsAdminAdvancedProcCall())
		return "Not permitted."
	var/number = parse_number(value, 0, AI_API_MAX_PRICE, FALSE)
	if(isnull(number))
		return "Prices must be a number from 0 to [AI_API_MAX_PRICE] (USD per million tokens)."
	pricing.overrides[price_index] = number
	return null

/// Sets the model id. Returns null or an error string.
/datum/controller/subsystem/ai_api/proc/set_model(value)
	if(IsAdminAdvancedProcCall())
		return "Not permitted."
	if(!is_valid_model_id(value))
		return "That is not a valid model id."
	model = value
	return null

/// Sets the model id used by cyborg brains. Returns null or an error string.
/datum/controller/subsystem/ai_api/proc/set_cyborg_model(value)
	if(IsAdminAdvancedProcCall())
		return "Not permitted."
	if(!is_valid_model_id(value))
		return "That is not a valid model id."
	cyborg_model = value
	return null

/// Returns TRUE if the value looks like a model id: short text of letters, digits and . _ : -
/datum/controller/subsystem/ai_api/proc/is_valid_model_id(value)
	var/static/regex/model_regex = regex(@"^[A-Za-z0-9._:-]+$")
	return istext(value) && length(value) <= AI_API_MAX_MODEL_LENGTH && model_regex.Find(value)

/// Applies the cyborg model from config, keeping the default when the configured value is not a valid id.
/datum/controller/subsystem/ai_api/proc/load_cyborg_model(value)
	if(IsAdminAdvancedProcCall())
		return
	if(is_valid_model_id(value))
		cyborg_model = value

/// Sets the endpoint. Only https, or plain http to the local machine for a mock server. Returns null or an error string.
/datum/controller/subsystem/ai_api/proc/set_endpoint(value)
	if(IsAdminAdvancedProcCall())
		return "Not permitted."
	var/static/regex/endpoint_regex = regex(@"^(https://[!-~]+|http://(127\.0\.0\.1|localhost)([:/][!-~]*)?)$")
	if(!istext(value) || length(value) > AI_API_MAX_ENDPOINT_LENGTH || !endpoint_regex.Find(value))
		return "The endpoint must be https://, or http://127.0.0.1 or http://localhost."
	endpoint = value
	return null

/// Sets the prompt cache lifetime, "5m" or "1h". Returns null or an error string.
/datum/controller/subsystem/ai_api/proc/set_cache_ttl(value)
	if(IsAdminAdvancedProcCall())
		return "Not permitted."
	if(!(value in list(AI_API_CACHE_TTL_5M, AI_API_CACHE_TTL_1H)))
		return "The cache TTL must be [AI_API_CACHE_TTL_5M] or [AI_API_CACHE_TTL_1H]."
	cache_ttl = value
	pricing.cache_ttl = value
	return null
