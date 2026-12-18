/// Shared code of the tools that read saved references.
/datum/ai_api_tool/reference

/// Returns the reference named in the input, or the error text as a string.
/datum/ai_api_tool/reference/proc/find_reference(datum/ai_api_brain/brain, list/input)
	var/id = lowertext(get_text_arg(input, "ref", AI_API_REFERENCE_MAX_ID_LENGTH) || "")
	if(!id)
		return "ref is missing or not text. Give a reference id such as ref-1, as shown in the tool result that mentioned it."
	var/datum/ai_api_reference_store/store = brain.get_reference_store()
	var/datum/ai_api_reference/reference = store.get(id)
	if(reference)
		return reference
	var/list/ids = store.get_ids()
	return "No reference [echo_text(id)] exists: it never did or it expired (references last [DisplayTimeText(AI_API_REFERENCE_LIFETIME)]). Live ones: [length(ids) ? ids.Join(", ") : "none"]. To get the data again, call the tool that produced it again (for example open_interface)."

/// Returns a numbered line, cut to the line length cap.
/datum/ai_api_tool/reference/proc/format_line(datum/ai_api_reference/reference, line_number)
	return "[line_number]: [copytext(reference.lines[line_number], 1, AI_API_REFERENCE_LINE_LENGTH + 1)]"

/// Finds the lines of a reference that contain some text.
/datum/ai_api_tool/reference/search_reference
	name = "search_reference"
	description = "Search a saved reference (such as ref-1, from a tool that had too much output to show) for lines containing some text. Case-insensitive. Returns matching line numbers with the line; read around them with read_reference."

/datum/ai_api_tool/reference/search_reference/build_input_schema()
	var/list/properties = list(
		"ref" = text_property("The reference id, such as ref-1.", AI_API_REFERENCE_MAX_ID_LENGTH),
		"query" = text_property("Text to look for.", AI_API_REFERENCE_MAX_QUERY_LENGTH),
	)
	return make_schema(properties, list("ref", "query"))

/datum/ai_api_tool/reference/search_reference/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_reference/reference = find_reference(brain, input)
	if(istext(reference))
		return error(reference)
	var/query = get_text_arg(input, "query", AI_API_REFERENCE_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "query", AI_API_REFERENCE_MAX_QUERY_LENGTH)] Give the text to look for.")
	var/list/found = list()
	var/match_count = 0
	for(var/line_number in 1 to length(reference.lines))
		if(!findtext(reference.lines[line_number], query))
			continue
		if(match_count++ < AI_API_REFERENCE_MAX_MATCHES)
			found += format_line(reference, line_number)
	if(!match_count)
		return success("No line of [reference.id] ([length(reference.lines)] lines) contains \"[query]\".")
	if(match_count > AI_API_REFERENCE_MAX_MATCHES)
		found += "...and [match_count - AI_API_REFERENCE_MAX_MATCHES] more matches. Use a more specific query."
	return success("[match_count] matching line(s) in [reference.id] ([reference.title], [length(reference.lines)] lines):\n[found.Join("\n")]")

/// Reads a range of lines of a reference.
/datum/ai_api_tool/reference/read_reference
	name = "read_reference"
	description = "Read lines of a saved reference (such as ref-1) by line number, without reading the whole thing."

/datum/ai_api_tool/reference/read_reference/build_input_schema()
	var/list/properties = list(
		"ref" = text_property("The reference id, such as ref-1.", AI_API_REFERENCE_MAX_ID_LENGTH),
		"start_line" = number_property("First line to read. Default 1.", 1, AI_API_REFERENCE_MAX_LINES),
		"line_count" = number_property("How many lines to read. Default and most [AI_API_REFERENCE_MAX_READ_LINES].", 1, AI_API_REFERENCE_MAX_READ_LINES),
	)
	return make_schema(properties, list("ref"))

/datum/ai_api_tool/reference/read_reference/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_reference/reference = find_reference(brain, input)
	if(istext(reference))
		return error(reference)
	var/total = length(reference.lines)
	var/start_line = 1
	if(!isnull(input?["start_line"]))
		start_line = get_number_arg(input, "start_line", 1, AI_API_REFERENCE_MAX_LINES)
		if(isnull(start_line))
			return error(describe_number_arg_problem(input, "start_line", 1, AI_API_REFERENCE_MAX_LINES))
		start_line = round(start_line)
	if(start_line > total)
		return error("start_line [start_line] is past the end: [reference.id] has [total] lines. [total ? "Use a start_line from 1 to [total]." : "It is empty."]")
	var/line_count = AI_API_REFERENCE_MAX_READ_LINES
	if(!isnull(input?["line_count"]))
		line_count = get_number_arg(input, "line_count", 1, AI_API_REFERENCE_MAX_READ_LINES)
		if(isnull(line_count))
			return error(describe_number_arg_problem(input, "line_count", 1, AI_API_REFERENCE_MAX_READ_LINES))
		line_count = round(line_count)
	var/end_line = min(start_line + line_count - 1, total)
	var/list/lines = list("[reference.id] ([reference.title]), lines [start_line]-[end_line] of [total]:")
	for(var/line_number in start_line to end_line)
		lines += format_line(reference, line_number)
	return success(lines.Join("\n"))
