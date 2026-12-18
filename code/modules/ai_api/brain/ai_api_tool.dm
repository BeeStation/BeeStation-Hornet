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

/datum/ai_api_tool/New()
	. = ..()
	input_schema = build_input_schema()

/// Returns the input schema. Subtypes override this, usually through make_schema().
/datum/ai_api_tool/proc/build_input_schema()
	return make_schema()

/// Returns the definition sent to the API.
/datum/ai_api_tool/proc/get_definition()
	return list("name" = name, "description" = description, "input_schema" = input_schema)

/// Runs the tool for a brain and returns a /datum/ai_api_tool_result. input is the model's arguments: untrusted.
/datum/ai_api_tool/proc/execute(datum/ai_api_brain/brain, list/input)
	return error("This tool is not implemented.")

/// Returns a successful result.
/datum/ai_api_tool/proc/success(text)
	return new /datum/ai_api_tool_result(text, FALSE)

/// Returns a failed result. The model sees the text and can try again.
/datum/ai_api_tool/proc/error(text)
	return new /datum/ai_api_tool_result(text, TRUE)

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
