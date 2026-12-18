GENERAL_PROTECT_DATUM(/datum/ai_api_key)

/**
 * Holds the API key, and nothing else.
 *
 * The key lives in its own datum so that no other datum (the subsystem, requests, anything an admin can
 * view-variables) ever has it as a var. The datum is protected from VV and proc calls, and the key is only
 * handed out inside request headers or compared during scrubbing.
 */
/datum/ai_api_key
	/// The secret. Never read this outside of this file.
	VAR_PRIVATE/key = ""

/datum/ai_api_key/New(initial_key)
	. = ..()
	set_key(initial_key)

/// Replaces the key. Whitespace is stripped, so a pasted trailing newline does not break authentication.
/datum/ai_api_key/proc/set_key(new_key)
	if(IsAdminAdvancedProcCall())
		return
	key = istext(new_key) ? trim(new_key) : ""

/// Returns TRUE if there is a key.
/datum/ai_api_key/proc/is_set()
	return length(key) > 0

/// Returns the headers for a Messages API request. These contain the key, so never log them.
/datum/ai_api_key/proc/get_headers(beta_header)
	if(IsAdminAdvancedProcCall())
		return list()
	var/list/headers = list(
		"x-api-key" = key,
		"anthropic-version" = AI_API_VERSION,
		"content-type" = "application/json",
	)
	if(beta_header)
		headers["anthropic-beta"] = beta_header
	return headers

/// Returns the text with every occurrence of the key replaced, for anything about to be stored or shown.
/datum/ai_api_key/proc/scrub(text)
	if(!istext(text) || !length(key))
		return text
	return replacetext(text, key, AI_API_REDACTED)
