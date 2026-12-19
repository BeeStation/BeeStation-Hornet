/**
 * Returns the text without control characters other than tab, newline and carriage return.
 *
 * json_encode writes most control characters as lone surrogates such as \udc07, which are not valid Unicode, and
 * the API rejects the whole request for one. Game text is cleaned with this before it goes into a request.
 */
/proc/ai_api_strip_control_chars(text)
	var/static/regex/control_chars = regex(@"[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]", "g")
	return control_chars.Replace("[text]", "")

/**
 * Encodes a Messages API request body.
 *
 * BYOND has no booleans and cannot tell an empty list from an empty object, so a plain json_encode would send
 * `"input":[]` for a tool call without arguments and `"is_error":1` for a failed tool, and the API rejects both.
 * Quotes inside text values are escaped by json_encode, so these patterns can only match real JSON structure.
 */
/proc/ai_api_json_encode(list/body)
	var/static/list/replacements = list(
		"\"input\":\[]" = "\"input\":{}", // \[ because [] in a DM string is an embedded expression.
		"\"properties\":\[]" = "\"properties\":{}",
		"\"is_error\":1" = "\"is_error\":true",
		"\"is_error\":0" = "\"is_error\":false",
	)
	var/encoded = json_encode(body)
	for(var/pattern in replacements)
		encoded = replacetext(encoded, pattern, replacements[pattern])
	return encoded
