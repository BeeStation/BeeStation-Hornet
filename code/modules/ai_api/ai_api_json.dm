/**
 * Encodes a Messages API request body.
 *
 * BYOND has no booleans and cannot tell an empty list from an empty object, so a plain json_encode would send
 * `"input":[]` for a tool call without arguments and `"is_error":1` for a failed tool, and the API rejects both.
 * Quotes inside text values are escaped by json_encode, so these patterns can only match real JSON structure.
 */
/proc/ai_api_json_encode(list/body)
	var/static/list/replacements = list(
		"\"input\":[]" = "\"input\":{}",
		"\"properties\":[]" = "\"properties\":{}",
		"\"is_error\":1" = "\"is_error\":true",
		"\"is_error\":0" = "\"is_error\":false",
	)
	var/encoded = json_encode(body)
	for(var/pattern in replacements)
		encoded = replacetext(encoded, pattern, replacements[pattern])
	return encoded
