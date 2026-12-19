/**
 * Talks to the Claude Messages API through rust-g, on behalf of the Claude-controlled AI.
 *
 * This file only holds state, the public entry points and the fire loop. The work is split out:
 * the key lives in /datum/ai_api_key, prices in /datum/ai_api_pricing, queueing in /datum/ai_api_limiter,
 * requests in /datum/ai_api_request. Result handling, owner/admin controls, settings and status text are
 * in code/modules/ai_api/.
 *
 * It does nothing unless enabled and a key is present. All requests are non-blocking.
 */
SUBSYSTEM_DEF(ai_api)
	name = "AI API"
	wait = 1 SECONDS
	ss_flags = SS_KEEP_TIMING // Rate limiting is in real time, not game time.
	runlevels = RUNLEVEL_LOBBY | RUNLEVEL_SETUP | RUNLEVEL_GAME | RUNLEVEL_POSTGAME

	/// Runtime on/off switch, starts from config.
	var/enabled = FALSE
	/// Kill switch hit. Nothing is sent until the owner re-enables.
	var/killed = FALSE
	/// Model id used when a request does not name one.
	var/model = AI_API_DEFAULT_MODEL
	/// Model id used by cyborg brains.
	var/cyborg_model = AI_API_MODEL_HAIKU
	/// Messages API URL.
	var/endpoint = AI_API_DEFAULT_ENDPOINT
	/// Minimum deciseconds between request starts.
	var/poll_interval = 10
	/// Events combined into one request by the brain.
	var/max_batch = 30
	/// Default max_tokens.
	var/max_tokens = AI_API_DEFAULT_MAX_TOKENS
	/// Most requests in flight.
	var/max_concurrent = 3
	/// Token count of one response above which brains compact their history.
	var/compact_threshold = AI_API_DEFAULT_COMPACT_THRESHOLD
	/// Seconds before a request is abandoned.
	var/request_timeout = 60
	/// Shut off at this total spend in USD. 0 disables.
	var/cost_limit = 0
	/// Whether the owner sees a chat line per response.
	var/show_cost_to_owner = FALSE
	/// Prompt cache lifetime, AI_API_CACHE_TTL_5M or AI_API_CACHE_TTL_1H.
	var/cache_ttl = AI_API_CACHE_TTL_5M
	/// Ckey of the person paying, from config.
	var/owner_ckey = ""

	/// Total spend in USD.
	var/total_cost = 0
	/// Total uncached input tokens.
	var/total_input_tokens = 0
	/// Total output tokens.
	var/total_output_tokens = 0
	/// Total tokens read from the prompt cache.
	var/total_cache_read_tokens = 0
	/// Total tokens written to the prompt cache.
	var/total_cache_write_tokens = 0
	/// Completed requests, including failed ones.
	var/total_requests = 0
	/// Requests that finished with an error.
	var/total_errors = 0
	/// Most recent error text. Scrubbed of the key.
	var/last_error

	/// Holds the API key. Nothing else may.
	var/datum/ai_api_key/key_holder
	/// Model names and prices.
	var/datum/ai_api_pricing/pricing
	/// Queue, concurrency and backoff.
	var/datum/ai_api_limiter/limiter
	/// What the AI and its controls have done. See log_activity().
	var/datum/ai_api_activity_log/activity_log
	/// Spend per source (front desk, planner, each cyborg, compaction), for the activity log window.
	var/datum/ai_api_cost_ledger/cost_ledger
	/// Every attached brain. They are processed from fire().
	var/list/datum/ai_api_brain/brains = list()

/datum/controller/subsystem/ai_api/Initialize()
	key_holder = new(CONFIG_GET(string/ai_api_key))
	activity_log = new()
	cost_ledger = new()
	pricing = new()
	limiter = new()
	load_settings_from_config()
	grant_owner_verbs()
	return SS_INIT_SUCCESS

/// Gives the control verbs to the owner if they connected before we knew who the owner was.
/datum/controller/subsystem/ai_api/proc/grant_owner_verbs()
	for(var/client/player as anything in GLOB.clients)
		if(!is_owner(player))
			continue
		player.add_verb(/client/proc/ai_api_control)
		player.add_verb(/client/proc/ai_api_activity_log)

/datum/controller/subsystem/ai_api/stat_entry(msg)
	msg = "[enabled ? "ON" : "OFF"][killed ? " KILLED" : ""]|in flight [length(limiter?.in_flight)]|queued [length(limiter?.queue)]|$[round(total_cost, 0.01)]"
	return ..()

/datum/controller/subsystem/ai_api/get_metrics()
	. = ..()
	var/list/custom = .["custom"]
	custom["in_flight"] = length(limiter?.in_flight)
	custom["queued"] = length(limiter?.queue)

/datum/controller/subsystem/ai_api/fire(resumed)
	if(!is_active())
		if(length(limiter.queue) || length(limiter.in_flight))
			cancel_all("the AI API is not active")
		return
	process_finished_requests()
	process_brains()
	if(limiter.can_start(max_concurrent))
		limiter.start_next(endpoint, key_holder, request_timeout)

/// Reads every request that has a result.
/datum/controller/subsystem/ai_api/proc/process_finished_requests()
	for(var/datum/ai_api_request/request as anything in limiter.get_finished(request_timeout))
		limiter.in_flight -= request
		handle_finished_request(request)

/// Lets every brain start work. Iterates a copy because brains detach themselves while processing.
/datum/controller/subsystem/ai_api/proc/process_brains()
	for(var/datum/ai_api_brain/brain as anything in brains.Copy())
		brain.process()

/// Adds a brain to the list that fire() processes.
/datum/controller/subsystem/ai_api/proc/register_brain(datum/ai_api_brain/brain)
	brains |= brain

/// Removes a brain from the list that fire() processes.
/datum/controller/subsystem/ai_api/proc/unregister_brain(datum/ai_api_brain/brain)
	brains -= brain

/// Returns the brain controlling this mob, or null.
/datum/controller/subsystem/ai_api/proc/get_brain_for(mob/pawn)
	for(var/datum/ai_api_brain/brain as anything in brains)
		if(brain.pawn == pawn)
			return brain
	return null

/// Copies every setting from config into runtime variables.
/datum/controller/subsystem/ai_api/proc/load_settings_from_config()
	if(IsAdminAdvancedProcCall())
		return
	enabled = CONFIG_GET(flag/ai_api_enabled)
	owner_ckey = ckey(CONFIG_GET(string/ai_api_owner))
	model = CONFIG_GET(string/ai_api_model) || AI_API_DEFAULT_MODEL
	load_cyborg_model(CONFIG_GET(string/ai_api_cyborg_model))
	endpoint = CONFIG_GET(string/ai_api_endpoint) || AI_API_DEFAULT_ENDPOINT
	poll_interval = CONFIG_GET(number/ai_api_poll_interval)
	wait = poll_interval
	max_batch = CONFIG_GET(number/ai_api_max_batch)
	max_tokens = CONFIG_GET(number/ai_api_max_tokens)
	max_concurrent = CONFIG_GET(number/ai_api_max_concurrent)
	compact_threshold = CONFIG_GET(number/ai_api_compact_threshold)
	request_timeout = CONFIG_GET(number/ai_api_request_timeout)
	cost_limit = CONFIG_GET(number/ai_api_cost_limit)
	cache_ttl = CONFIG_GET(string/ai_api_cache_ttl)
	pricing.cache_ttl = cache_ttl
	pricing.overrides[AI_API_PRICE_INPUT] = CONFIG_GET(number/ai_api_price_input)
	pricing.overrides[AI_API_PRICE_OUTPUT] = CONFIG_GET(number/ai_api_price_output)
	pricing.overrides[AI_API_PRICE_CACHE_WRITE] = CONFIG_GET(number/ai_api_price_cache_write)
	pricing.overrides[AI_API_PRICE_CACHE_READ] = CONFIG_GET(number/ai_api_price_cache_read)

/// Returns TRUE if requests may be sent: enabled, not killed, and a key is set.
/datum/controller/subsystem/ai_api/proc/is_active()
	return enabled && !killed && has_api_key()

/// Returns TRUE if an API key is set.
/datum/controller/subsystem/ai_api/proc/has_api_key()
	return key_holder?.is_set()

/// Returns TRUE if the client is the configured key owner.
/datum/controller/subsystem/ai_api/proc/is_owner(client/user)
	return user && length(owner_ckey) && user.ckey == owner_ckey

/// Returns TRUE if the client is the owner or an admin.
/datum/controller/subsystem/ai_api/proc/can_control(client/user)
	return is_owner(user) || check_rights_for(user, R_ADMIN)

/// Returns the in-game name for a model id, or the id itself if unknown.
/datum/controller/subsystem/ai_api/proc/get_model_display_name(model_id)
	return pricing.get_display_name(model_id)

/// Returns list(input, output, cache_write, cache_read) in USD per million tokens.
/datum/controller/subsystem/ai_api/proc/get_prices(model_id, prompt_tokens = 0)
	return pricing.get_prices(model_id, prompt_tokens)

/// Returns the cost in USD of a response's usage object.
/datum/controller/subsystem/ai_api/proc/calculate_cost(model_id, list/usage)
	return pricing.calculate_cost(model_id, usage)

/**
 * Queues a Messages API request. body is an assoc list (model, max_tokens, system, messages, tools...).
 *
 * on_complete is invoked once with the /datum/ai_api_request as its only argument, whatever the outcome.
 * Returns the request, or null if the API is disabled, killed or has no key.
 * auto_cache adds top-level cache_control; pass FALSE when the caller places its own block-level breakpoint.
 * extra_beta_headers are joined into one anthropic-beta header.
 * Never add temperature, top_p or top_k: API version 2026-10-21 rejects them.
 */
/datum/controller/subsystem/ai_api/proc/send_request(list/body, datum/callback/on_complete, source_name, auto_cache = TRUE, list/extra_beta_headers = null)
	if(IsAdminAdvancedProcCall())
		log_admin_private("[key_name(usr)] tried to send an AI API request by proc call.")
		message_admins("[key_name_admin(usr)] tried to send an AI API request by proc call.")
		return null
	if(!is_active() || !islist(body))
		return null
	body = body.Copy()
	body["model"] ||= model
	body["max_tokens"] ||= max_tokens
	if(auto_cache && !body["cache_control"])
		body["cache_control"] = get_cache_control()
	var/datum/ai_api_request/request = new(body, on_complete, source_name)
	if(length(extra_beta_headers))
		request.beta_header = extra_beta_headers.Join(",")
	var/datum/ai_api_request/dropped = limiter.enqueue(request)
	if(dropped)
		fail_request(dropped, "request queue full, oldest request dropped")
	return request

/// Returns the top-level cache_control block. This is the API's automatic caching: the breakpoint follows the growing history.
/datum/controller/subsystem/ai_api/proc/get_cache_control()
	var/list/cache_control = list("type" = "ephemeral")
	if(cache_ttl == AI_API_CACHE_TTL_1H)
		cache_control["ttl"] = AI_API_CACHE_TTL_1H
	return cache_control

/// Finishes a request with an error and calls its callback.
/datum/controller/subsystem/ai_api/proc/fail_request(datum/ai_api_request/request, reason)
	request.error = reason
	total_requests++
	total_errors++
	last_error = reason
	log_activity(request.source_name || AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_ERROR, reason)
	request.complete()

/// Fails every queued and in-flight request.
/datum/controller/subsystem/ai_api/proc/cancel_all(reason)
	for(var/datum/ai_api_request/request as anything in limiter.drain())
		fail_request(request, reason)

/*
 * Threat: the key is sent to whatever endpoint we hold, so an admin who could change the endpoint (or the
 * owner, or swap the key holder) could redirect the owner's key to a server they control. Spending controls
 * (switches, limits, prices, totals), the activity log and the brain list are owner-only for the same reason.
 * Those vars are therefore not editable through VV, and the procs that change settings or send requests
 * refuse admin proc calls.
 */
/datum/controller/subsystem/ai_api/vv_edit_var(var_name, var_value)
	var/static/list/protected_vars = list(
		NAMEOF_STATIC(src, endpoint),
		NAMEOF_STATIC(src, owner_ckey),
		NAMEOF_STATIC(src, key_holder),
		NAMEOF_STATIC(src, pricing),
		NAMEOF_STATIC(src, limiter),
		NAMEOF_STATIC(src, enabled),
		NAMEOF_STATIC(src, killed),
		NAMEOF_STATIC(src, model),
		NAMEOF_STATIC(src, cyborg_model),
		NAMEOF_STATIC(src, poll_interval),
		NAMEOF_STATIC(src, max_batch),
		NAMEOF_STATIC(src, max_tokens),
		NAMEOF_STATIC(src, max_concurrent),
		NAMEOF_STATIC(src, compact_threshold),
		NAMEOF_STATIC(src, request_timeout),
		NAMEOF_STATIC(src, cost_limit),
		NAMEOF_STATIC(src, show_cost_to_owner),
		NAMEOF_STATIC(src, cache_ttl),
		NAMEOF_STATIC(src, total_cost),
		NAMEOF_STATIC(src, total_input_tokens),
		NAMEOF_STATIC(src, total_output_tokens),
		NAMEOF_STATIC(src, total_cache_read_tokens),
		NAMEOF_STATIC(src, total_cache_write_tokens),
		NAMEOF_STATIC(src, total_requests),
		NAMEOF_STATIC(src, total_errors),
		NAMEOF_STATIC(src, last_error),
		NAMEOF_STATIC(src, activity_log),
		NAMEOF_STATIC(src, cost_ledger),
		NAMEOF_STATIC(src, brains),
	)
	if(var_name in protected_vars)
		return FALSE
	return ..()
