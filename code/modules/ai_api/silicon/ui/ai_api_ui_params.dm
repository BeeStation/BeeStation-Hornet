/**
 * Checks the params the model sends with an interface action.
 *
 * Params are untrusted, exactly like params from a hostile client. tgui sends params as decoded JSON, so numbers and
 * text pass through as they are. Nothing else does: no nested lists, no markup, and no game refs. The model names a
 * device by the handle ("#12") that open_interface showed, and a handle is turned into the ref only if the open
 * interface's data held that ref. A ref written by the model is refused and never located.
 */
/datum/ai_api_ui_params
	/// The params that passed, using the registry's own spelling of known keys.
	var/list/clean = list()

/// Checks raw against the keys the registry lists for the action. Returns null if it is fine, else the reason.
/datum/ai_api_ui_params/proc/validate(raw, list/allowed_keys, dynamic, datum/ai_api_ui_session/session)
	if(isnull(raw))
		return null
	if(!islist(raw))
		return "params must be an object of names and values, for example {\"amount\": 5}."
	var/list/source = raw
	if(length(source) > AI_API_UI_MAX_PARAMS)
		return "Too many params: at most [AI_API_UI_MAX_PARAMS] are allowed. Send only the ones the action lists."
	for(var/key in source)
		var/problem = check_pair(key, source[key], allowed_keys, dynamic, session)
		if(problem)
			return problem
	return null

/// Checks one param and adds it to clean. Returns null if it is fine, else the reason.
/datum/ai_api_ui_params/proc/check_pair(key, value, list/allowed_keys, dynamic, datum/ai_api_ui_session/session)
	var/static/regex/key_regex = regex("^\[a-zA-Z0-9_-]+$")
	if(!istext(key) || length(key) > AI_API_UI_MAX_KEY_LENGTH || !key_regex.Find(key))
		return "A param name is not valid: use letters, digits, _ and - only, up to [AI_API_UI_MAX_KEY_LENGTH] characters."
	var/known_key = find_known_key(key, allowed_keys)
	if(!known_key && !dynamic)
		return "Unknown param \"[key]\" for this action. Known params: [length(allowed_keys) ? english_list(allowed_keys) : "none"]."
	if(ai_api_is_bare_handle(value))
		return translate_handle(known_key || key, ai_api_extract_handle(value), session)
	var/problem = check_value(key, value, session)
	if(problem)
		return problem
	clean[known_key || key] = value
	return null

/// Puts the ref of the thing a handle names in clean. Returns null if the open interface showed that thing, else the reason.
/datum/ai_api_ui_params/proc/translate_handle(key, handle, datum/ai_api_ui_session/session)
	var/ref_text = session.ref_of_handle(handle)
	if(!ref_text)
		return "No device [handle] in this interface; its devices are [session.describe_shown_handles()]. Call open_interface and use a handle exactly as it appears in the data."
	clean[key] = ref_text
	return null

/// Returns the registry's own spelling of key, or null if the registry does not list it. The match is exact.
/datum/ai_api_ui_params/proc/find_known_key(key, list/allowed_keys)
	for(var/known in allowed_keys)
		if(known == key)
			return known
	return null

/// Checks a param value. Returns null if it is fine, else the reason.
/datum/ai_api_ui_params/proc/check_value(key, value, datum/ai_api_ui_session/session)
	if(isnum(value))
		return check_number(key, value)
	if(istext(value))
		return check_text(key, value, session)
	return "Param \"[key]\" must be a text or a number, not a list, object or boolean. Send 1 or 0 for a toggle."

/// Numbers must be finite, not negative and not huge.
/datum/ai_api_ui_params/proc/check_number(key, value)
	if(isnan(value) || isinf(value) || value < 0 || value > AI_API_UI_MAX_NUMBER)
		return "Param \"[key]\" must be a number from 0 to [AI_API_UI_MAX_NUMBER]."
	return null

/// Text may not hold markup or control characters, or a game ref.
/datum/ai_api_ui_params/proc/check_text(key, value, datum/ai_api_ui_session/session)
	var/static/regex/bad_text_regex = regex("\[<>\\x00-\\x08\\x0B\\x0C\\x0E-\\x1F]")
	if(length(value) > AI_API_UI_MAX_VALUE_LENGTH)
		return "Param \"[key]\" is longer than [AI_API_UI_MAX_VALUE_LENGTH] characters. Shorten it."
	if(bad_text_regex.Find(value))
		return "Param \"[key]\" may not contain < or > or control characters."
	if(session.looks_like_ref(value))
		return "Param \"[key]\" looks like a game ref, which you cannot use. Use the #handle that open_interface shows for the device, such as \"#12\"."
	return null
