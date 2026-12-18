/// Models offered in the "Set model" list. Anything else can be entered through "Custom...".
GLOBAL_LIST_INIT(ai_api_known_models, list(AI_API_MODEL_SONNET, AI_API_MODEL_HAIKU, AI_API_MODEL_OPUS, AI_API_MODEL_FABLE))

#define AI_API_CONTROL_TITLE "AI API Control"

#define AI_API_MENU_STATUS "Status"
#define AI_API_MENU_ENABLE "Enable"
#define AI_API_MENU_DISABLE "Disable"
#define AI_API_MENU_KILL "Kill switch"
#define AI_API_MENU_ACTIVITY_LOG "View activity log"
#define AI_API_MENU_MODEL "Set model"
#define AI_API_MENU_POLL "Set poll interval"
#define AI_API_MENU_BATCH "Set max batch"
#define AI_API_MENU_TOKENS "Set max tokens"
#define AI_API_MENU_CONCURRENT "Set max concurrent"
#define AI_API_MENU_COST_LIMIT "Set cost limit"
#define AI_API_MENU_PRICES "Set prices"
#define AI_API_MENU_COST_LINES "Toggle cost lines"
#define AI_API_MENU_CACHE_TTL "Set cache lifetime"
#define AI_API_MENU_KEY "Set API key"
#define AI_API_MENU_TEST "Send test request"
#define AI_API_MENU_CUSTOM_MODEL "Custom..."
#define AI_API_KILL_CONFIRM "Kill"
#define AI_API_KILL_CANCEL "Cancel"
/// Input limits for the numeric settings.
#define AI_API_CONTROL_MAX_POLL_INTERVAL 6000
#define AI_API_CONTROL_MAX_BATCH 50
#define AI_API_CONTROL_MIN_TOKENS 16
#define AI_API_CONTROL_MAX_TOKENS 64000
#define AI_API_CONTROL_MAX_CONCURRENT 20
#define AI_API_CONTROL_MAX_COST_LIMIT 100000
#define AI_API_CONTROL_MAX_PRICE 10000
#define AI_API_CONTROL_MAX_TEXT_LENGTH 100
#define AI_API_CONTROL_MAX_KEY_LENGTH 300

/client/proc/ai_api_control()
	set name = "AI API Control"
	set category = "OOC"
	set desc = "Status, settings and kill switch for the Claude-controlled AI."

	if(!SSai_api || !SSai_api.can_control(src))
		to_chat(src, span_warning("You do not have access to the AI API controls."), confidential = TRUE)
		return
	var/datum/ai_api_control_menu/menu = new(ckey)
	menu.open()
	qdel(menu)

/**
 * Menu logic for the AI API control verb.
 *
 * Holds only a ckey, never a client reference. Every proc that follows a sleeping tgui input re-fetches the
 * client through get_controller() or get_owner(), so a disconnect or a loss of rights cancels the action.
 */
/datum/ai_api_control_menu
	/// ckey of the user the menu belongs to.
	var/user_ckey

/datum/ai_api_control_menu/New(new_ckey)
	. = ..()
	user_ckey = new_ckey

/// Returns the connected client if they can still control the API, otherwise null.
/datum/ai_api_control_menu/proc/get_controller()
	var/client/user = GLOB.directory[user_ckey]
	if(!user || !SSai_api.can_control(user))
		return null
	return user

/// Returns the connected client if they are still the API key owner, otherwise null.
/datum/ai_api_control_menu/proc/get_owner()
	var/client/user = GLOB.directory[user_ckey]
	if(!user || !SSai_api.is_owner(user))
		return null
	return user

/// Lists the menu entries the given user may pick.
/datum/ai_api_control_menu/proc/build_options(client/user)
	var/list/options = list(AI_API_MENU_STATUS)
	var/is_owner = SSai_api.is_owner(user)
	if(SSai_api.enabled)
		options += AI_API_MENU_DISABLE
	else if(is_owner)
		options += AI_API_MENU_ENABLE
	options += AI_API_MENU_ACTIVITY_LOG
	options += AI_API_MENU_KILL
	if(is_owner)
		options += list(
			AI_API_MENU_MODEL,
			AI_API_MENU_POLL,
			AI_API_MENU_BATCH,
			AI_API_MENU_TOKENS,
			AI_API_MENU_CONCURRENT,
			AI_API_MENU_COST_LIMIT,
			AI_API_MENU_PRICES,
			AI_API_MENU_COST_LINES,
			AI_API_MENU_CACHE_TTL,
			AI_API_MENU_KEY,
			AI_API_MENU_TEST,
		)
	return options

/// Shows the main menu and runs the chosen action.
/datum/ai_api_control_menu/proc/open()
	var/client/user = get_controller()
	if(!user)
		return
	var/list/options = build_options(user)
	var/choice = tgui_input_list(user, "Choose an action.", AI_API_CONTROL_TITLE, options)
	if(!(choice in options))
		return
	// The input slept, so the rights may have changed.
	user = get_controller()
	if(!user)
		return
	run_action(user, choice)

/// Dispatches a menu choice. Owner-only choices are rejected for everyone else.
/datum/ai_api_control_menu/proc/run_action(client/user, choice)
	switch(choice)
		if(AI_API_MENU_STATUS)
			show_status(user)
		if(AI_API_MENU_ACTIVITY_LOG)
			user.show_ai_api_activity_log()
		if(AI_API_MENU_KILL)
			kill_switch(user)
		if(AI_API_MENU_DISABLE)
			report(user, SSai_api.set_enabled(user, FALSE))
		else
			if(!SSai_api.is_owner(user))
				to_chat(user, span_warning("Only the API key owner can do that."), confidential = TRUE)
				return
			run_owner_action(user, choice)

/// Dispatches the owner-only choices.
/datum/ai_api_control_menu/proc/run_owner_action(client/user, choice)
	switch(choice)
		if(AI_API_MENU_ENABLE)
			report(user, SSai_api.set_enabled(user, TRUE))
		if(AI_API_MENU_MODEL)
			set_model()
		if(AI_API_MENU_POLL)
			set_number_setting(AI_API_SETTING_POLL_INTERVAL, "Minimum time between requests, in deciseconds (10 = 1 second).", SSai_api.poll_interval, 1, AI_API_CONTROL_MAX_POLL_INTERVAL)
		if(AI_API_MENU_BATCH)
			set_number_setting(AI_API_SETTING_MAX_BATCH, "Maximum events combined into one request.", SSai_api.max_batch, 1, AI_API_CONTROL_MAX_BATCH)
		if(AI_API_MENU_TOKENS)
			set_number_setting(AI_API_SETTING_MAX_TOKENS, "Maximum output tokens per request.", SSai_api.max_tokens, AI_API_CONTROL_MIN_TOKENS, AI_API_CONTROL_MAX_TOKENS)
		if(AI_API_MENU_CONCURRENT)
			set_number_setting(AI_API_SETTING_MAX_CONCURRENT, "Maximum requests in flight at once.", SSai_api.max_concurrent, 1, AI_API_CONTROL_MAX_CONCURRENT)
		if(AI_API_MENU_COST_LIMIT)
			set_number_setting(AI_API_SETTING_COST_LIMIT, "Total cost limit in USD. The API shuts off when it is reached. 0 disables the limit.", SSai_api.cost_limit, 0, AI_API_CONTROL_MAX_COST_LIMIT, FALSE)
		if(AI_API_MENU_PRICES)
			set_prices()
		if(AI_API_MENU_COST_LINES)
			toggle_cost_lines(user)
		if(AI_API_MENU_CACHE_TTL)
			set_cache_ttl()
		if(AI_API_MENU_KEY)
			set_api_key()
		if(AI_API_MENU_TEST)
			send_test_request(user)

/// Prints the result of a settings call. A null result means success, otherwise it is error text.
/datum/ai_api_control_menu/proc/report(client/user, error)
	if(error)
		to_chat(user, span_warning("[error]"), confidential = TRUE)
	else
		to_chat(user, span_notice("Done."), confidential = TRUE)

/// Prints the status lines of the subsystem.
/datum/ai_api_control_menu/proc/show_status(client/user)
	for(var/line in SSai_api.get_status_lines())
		to_chat(user, span_notice("[line]"), confidential = TRUE)

/// Asks for confirmation, then kills the API. Available to the owner and to admins.
/datum/ai_api_control_menu/proc/kill_switch(client/user)
	var/confirmation = tgui_alert(user, "Kill the AI API? This disables it immediately and cancels pending requests.", AI_API_CONTROL_TITLE, list(AI_API_KILL_CONFIRM, AI_API_KILL_CANCEL))
	if(confirmation != AI_API_KILL_CONFIRM)
		return
	user = get_controller()
	if(!user)
		return
	SSai_api.kill(user, "Kill switch used from the control verb.")

/// Asks the owner for a number within the given range and applies it to the setting.
/datum/ai_api_control_menu/proc/set_number_setting(setting, prompt, current, min_value, max_value, round_value = TRUE)
	var/client/user = get_owner()
	if(!user)
		return
	var/value = tgui_input_number(user, prompt, AI_API_CONTROL_TITLE, current, max_value, min_value, round_value = round_value)
	user = get_owner()
	if(!user || !isnum(value))
		return
	if(value < min_value || value > max_value)
		to_chat(user, span_warning("That value is out of range."), confidential = TRUE)
		return
	report(user, SSai_api.set_setting(user, setting, value))

/// Lets the owner pick a known model or type a custom id.
/datum/ai_api_control_menu/proc/set_model()
	var/client/user = get_owner()
	if(!user)
		return
	var/list/models = GLOB.ai_api_known_models.Copy()
	models += AI_API_MENU_CUSTOM_MODEL
	var/new_model = tgui_input_list(user, "Current model: [SSai_api.model]", AI_API_CONTROL_TITLE, models)
	user = get_owner()
	if(!user || !(new_model in models))
		return
	if(new_model == AI_API_MENU_CUSTOM_MODEL)
		new_model = trim(tgui_input_text(user, "Enter the model id.", AI_API_CONTROL_TITLE, SSai_api.model, max_length = AI_API_CONTROL_MAX_TEXT_LENGTH))
		user = get_owner()
		if(!user || !length(new_model))
			return
	report(user, SSai_api.set_setting(user, AI_API_SETTING_MODEL, new_model))

/// Prompts for the four per-million-token prices of the current model and applies them.
/datum/ai_api_control_menu/proc/set_prices()
	var/client/user = get_owner()
	if(!user)
		return
	var/list/prices = SSai_api.get_prices(SSai_api.model)
	var/list/price_names = list("Input", "Output", "Cache write", "Cache read")
	var/list/price_settings = list(AI_API_SETTING_PRICE_INPUT, AI_API_SETTING_PRICE_OUTPUT, AI_API_SETTING_PRICE_CACHE_WRITE, AI_API_SETTING_PRICE_CACHE_READ)
	var/list/new_prices = list()
	for(var/i in 1 to length(price_names))
		var/value = tgui_input_number(user, "[price_names[i]] price in USD per million tokens (current: [prices[i]]).", AI_API_CONTROL_TITLE, prices[i], AI_API_CONTROL_MAX_PRICE, 0, round_value = FALSE)
		user = get_owner()
		if(!user || !isnum(value) || value < 0 || value > AI_API_CONTROL_MAX_PRICE)
			return
		new_prices += value
	for(var/i in 1 to length(price_settings))
		var/error = SSai_api.set_setting(user, price_settings[i], new_prices[i])
		if(error)
			to_chat(user, span_warning("[error]"), confidential = TRUE)
			return
	to_chat(user, span_notice("Prices updated."), confidential = TRUE)

/// Flips whether cost lines are shown to the owner.
/datum/ai_api_control_menu/proc/toggle_cost_lines(client/user)
	var/new_value = !SSai_api.show_cost_to_owner
	var/error = SSai_api.set_setting(user, AI_API_SETTING_SHOW_COST, new_value)
	report(user, error)
	if(!error)
		to_chat(user, span_notice("Cost lines are now [new_value ? "shown" : "hidden"]."), confidential = TRUE)

/// Lets the owner choose how long prompt cache entries live. Longer costs more per cache write but survives quiet periods.
/datum/ai_api_control_menu/proc/set_cache_ttl()
	var/client/user = get_owner()
	if(!user)
		return
	var/list/lifetimes = list(AI_API_CACHE_TTL_5M, AI_API_CACHE_TTL_1H)
	var/prompt = "Current: [SSai_api.cache_ttl]. A 1h cache costs 2x the base input price per cache write (5m costs 1.25x), but survives quiet periods."
	var/new_ttl = tgui_input_list(user, prompt, AI_API_CONTROL_TITLE, lifetimes)
	user = get_owner()
	if(!user || !(new_ttl in lifetimes))
		return
	report(user, SSai_api.set_setting(user, AI_API_SETTING_CACHE_TTL, new_ttl))

/// Asks the owner for the API key. The key is never echoed back or logged, and tgui text input cannot mask it.
/datum/ai_api_control_menu/proc/set_api_key()
	var/client/user = get_owner()
	if(!user)
		return
	var/new_key = tgui_input_text(user, "Enter the API key. It is only kept in memory and is never shown again.", AI_API_CONTROL_TITLE, max_length = AI_API_CONTROL_MAX_KEY_LENGTH, encode = FALSE)
	user = get_owner()
	if(!user || !length(new_key))
		return
	var/error = SSai_api.set_api_key(user, trim(new_key))
	new_key = null
	report(user, error)

#undef AI_API_CONTROL_TITLE
#undef AI_API_MENU_STATUS
#undef AI_API_MENU_ENABLE
#undef AI_API_MENU_DISABLE
#undef AI_API_MENU_KILL
#undef AI_API_MENU_ACTIVITY_LOG
#undef AI_API_MENU_MODEL
#undef AI_API_MENU_POLL
#undef AI_API_MENU_BATCH
#undef AI_API_MENU_TOKENS
#undef AI_API_MENU_CONCURRENT
#undef AI_API_MENU_COST_LIMIT
#undef AI_API_MENU_PRICES
#undef AI_API_MENU_COST_LINES
#undef AI_API_MENU_CACHE_TTL
#undef AI_API_MENU_KEY
#undef AI_API_MENU_TEST
#undef AI_API_MENU_CUSTOM_MODEL
#undef AI_API_KILL_CONFIRM
#undef AI_API_KILL_CANCEL
#undef AI_API_CONTROL_MAX_POLL_INTERVAL
#undef AI_API_CONTROL_MAX_BATCH
#undef AI_API_CONTROL_MIN_TOKENS
#undef AI_API_CONTROL_MAX_TOKENS
#undef AI_API_CONTROL_MAX_CONCURRENT
#undef AI_API_CONTROL_MAX_COST_LIMIT
#undef AI_API_CONTROL_MAX_PRICE
#undef AI_API_CONTROL_MAX_TEXT_LENGTH
#undef AI_API_CONTROL_MAX_KEY_LENGTH
