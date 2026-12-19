/**
 * Something the model can do. One instance per brain, created at attach.
 *
 * The brain dispatches by name, whatever shape get_definition() returns, so a subtype may override it
 * (the memory tool returns a bare typed definition). Definitions are sent with every request and must
 * never change during a round, or the prompt cache breaks.
 */
/datum/ai_api_tool
	/// API tool name, snake_case. Must be unique within a brain.
	var/name
	/// What the model is told the tool does. Keep it short: it is sent with every request.
	var/description
	/// JSON schema of the input, as an assoc list. Built in New() by build_input_schema().
	var/list/input_schema
	/// TRUE if a successful call tells the model nothing new, so its result may wait for the next wave instead of starting a request.
	var/fire_and_forget = FALSE
	/// A note for the next result, such as "(eye moved to 3,4)". success() and error() add it to their text once.
	var/pending_note

/// Returns TRUE if a successful call with this input tells the model nothing new. A tool whose answer depends on the input overrides this, so the state of an earlier call never leaks into this one.
/datum/ai_api_tool/proc/is_fire_and_forget(list/input)
	return fire_and_forget

/datum/ai_api_tool/New()
	. = ..()
	input_schema = build_input_schema()

/// Returns the input schema. Subtypes override this, usually through make_schema().
/datum/ai_api_tool/proc/build_input_schema()
	return make_schema()

/// Returns the definition sent to the API.
/datum/ai_api_tool/proc/get_definition()
	var/compact_description = get_compact_description()
	if(compact_description)
		return list("name" = name, "description" = compact_description, "input_schema" = ai_api_strip_property_descriptions(input_schema))
	return list("name" = name, "description" = description, "input_schema" = input_schema)

/// Runs the tool for a brain and returns a /datum/ai_api_tool_result. input is the model's arguments: untrusted.
/datum/ai_api_tool/proc/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	RETURN_TYPE(/datum/ai_api_tool_result)
	return error("This tool is not implemented.")

/// Returns a successful result.
/datum/ai_api_tool/proc/success(text)
	RETURN_TYPE(/datum/ai_api_tool_result)
	return new /datum/ai_api_tool_result(with_pending_note(text), FALSE)

/// Returns a failed result. The model sees the text and can try again.
/datum/ai_api_tool/proc/error(text)
	RETURN_TYPE(/datum/ai_api_tool_result)
	return new /datum/ai_api_tool_result(with_pending_note(text), TRUE)

/// Returns the text with the pending note before it on its own line, and clears the note.
/datum/ai_api_tool/proc/with_pending_note(text)
	if(!pending_note)
		return text
	var/note = pending_note
	pending_note = null
	return "[note]\n[text]"

/// Returns a compact usage line built from the input schema, such as "Usage: name(destination: string, required, note: string) - Does a thing." Capped at AI_API_USAGE_LINE_MAX_LENGTH.
/datum/ai_api_tool/proc/get_usage_line()
	if(!islist(input_schema))
		return ""
	if(get_compact_description())
		return get_full_usage_line()
	var/list/properties = input_schema["properties"]
	var/list/required = input_schema["required"]
	var/list/arguments = list()
	for(var/argument_name in properties)
		var/list/property = properties[argument_name]
		if(!islist(property))
			continue
		var/type_text = islist(property["enum"]) ? jointext(property["enum"], "|") : "[property["type"]]"
		arguments += "[argument_name]: [type_text][(argument_name in required) ? ", required" : ""]"
	var/sentence_end = findtext(description, ". ")
	var/first_sentence = sentence_end ? copytext(description, 1, sentence_end + 1) : description
	return copytext("Usage: [name]([arguments.Join("; ")]) - [first_sentence]", 1, AI_API_USAGE_LINE_MAX_LENGTH + 1)

/// Appends the usage line to a failed result, unless the text already has one.
/datum/ai_api_tool/proc/add_usage_to_error(datum/ai_api_tool_result/result)
	if(!result?.is_error || findtext(result.text, "Usage:"))
		return
	var/usage_line = get_usage_line()
	if(length(usage_line))
		result.text = "[result.text]\n[usage_line]"

/// Returns an object schema. properties is an assoc list of name to property schema, required a list of names.
/datum/ai_api_tool/proc/make_schema(list/properties, list/required)
	var/list/schema = list("type" = "object")
	// json_encode writes an empty list as [], which the API rejects as properties, so a tool without arguments leaves it out.
	if(length(properties))
		schema["properties"] = properties
	if(length(required))
		schema["required"] = required
	return schema

/// Returns the schema of a text argument.
/datum/ai_api_tool/proc/text_property(description, max_length)
	var/list/property = list("type" = "string", "description" = description)
	if(max_length)
		property["maxLength"] = max_length
	return property

/// Returns the schema of a number argument.
/datum/ai_api_tool/proc/number_property(description, min_value, max_value)
	return list("type" = "number", "description" = description, "minimum" = min_value, "maximum" = max_value)

/// Returns the schema of an argument that must be one of options.
/datum/ai_api_tool/proc/choice_property(description, list/options)
	return list("type" = "string", "description" = description, "enum" = options)

/// Returns the trimmed text argument, or null if it is missing, not text, empty or longer than max_length. Callers sanitise before output.
/datum/ai_api_tool/proc/get_text_arg(list/input, key, max_length)
	var/value = input?[key]
	if(!istext(value))
		return null
	value = trim(value)
	if(!length(value) || length(value) > max_length)
		return null
	return value

/// Returns the argument only if it is one of options.
/datum/ai_api_tool/proc/get_choice_arg(list/input, key, list/options)
	var/value = input?[key]
	if(!istext(value) || !(value in options))
		return null
	return value

/// Returns the numeric argument, or null if it is missing, not a finite number or outside min_value to max_value.
/datum/ai_api_tool/proc/get_number_arg(list/input, key, min_value, max_value)
	var/value = input?[key]
	if(!isnum(value) || isnan(value) || isinf(value) || value < min_value || value > max_value)
		return null
	return value

/// Returns the argument as TRUE or FALSE, or default if it is missing, or null if it is there but is not a yes or no. Check the result with isnull(), as null equals FALSE in a plain comparison.
/// Accepts true/false, 1/0, "1"/"0", "true"/"false", "on"/"off" and "yes"/"no", in any case.
/datum/ai_api_tool/proc/get_bool_arg(list/input, key, default)
	var/value = input?[key]
	if(isnull(value))
		return default
	return parse_bool(value)

/// Returns TRUE or FALSE for a yes or no written as a number or as text, or null if it is neither.
/datum/ai_api_tool/proc/parse_bool(value)
	var/static/list/true_words = list("1", "true", "on", "yes")
	var/static/list/false_words = list("0", "false", "off", "no")
	if(isnum(value))
		return value == 1 ? TRUE : (value == 0 ? FALSE : null)
	if(!istext(value))
		return null
	var/word = LOWER_TEXT(trim(value))
	if(word in true_words)
		return TRUE
	if(word in false_words)
		return FALSE
	return null

/// Returns why get_bool_arg() gave null for an argument, as a sentence the model can act on.
/datum/ai_api_tool/proc/describe_bool_arg_problem(list/input, key)
	if(isnull(input?[key]))
		return "[key] is missing. Give true or false."
	return "[key] must be true or false (1, 0, \"on\", \"off\", \"yes\" or \"no\" also work), not [echo_text(input[key])]."

/// Longest piece of model input an error message repeats back.
#define AI_API_ERROR_ECHO_LENGTH 40

/// Returns untrusted input in a form that is safe to put in an error message: quoted, on one line and cut short.
/datum/ai_api_tool/proc/echo_text(value)
	if(isnum(value))
		return "[value]"
	if(!istext(value))
		return "(nothing)"
	var/text = replacetext(replacetext(value, "\n", " "), "\t", " ")
	if(length(text) > AI_API_ERROR_ECHO_LENGTH)
		text = "[copytext(text, 1, AI_API_ERROR_ECHO_LENGTH + 1)]..."
	return "\"[text]\""

/// Returns why get_text_arg() rejected an argument, as a sentence the model can act on.
/datum/ai_api_tool/proc/describe_text_arg_problem(list/input, key, max_length)
	var/value = input?[key]
	if(isnull(value))
		return "[key] is missing."
	if(!istext(value))
		return "[key] must be text, not [isnum(value) ? "a number" : "a list or other value"]."
	var/trimmed_length = length(trim(value))
	if(!trimmed_length)
		return "[key] is empty."
	return "[key] is [trimmed_length] characters long, over the limit of [max_length]. Shorten it."

/// Returns why get_number_arg() rejected an argument, as a sentence the model can act on.
/datum/ai_api_tool/proc/describe_number_arg_problem(list/input, key, min_value, max_value)
	var/value = input?[key]
	if(isnull(value))
		return "[key] is missing. Give a number from [min_value] to [max_value]."
	if(!isnum(value) || isnan(value) || isinf(value))
		return "[key] must be a plain number from [min_value] to [max_value], not [echo_text(value)]."
	return "[key] is [value], outside the allowed range of [min_value] to [max_value]."

#undef AI_API_ERROR_ECHO_LENGTH
