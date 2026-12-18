/// What a tool returns to the model.
/datum/ai_api_tool_result
	/// Text sent back to the model.
	var/text
	/// TRUE if the tool failed.
	var/is_error = FALSE

/datum/ai_api_tool_result/New(text, is_error = FALSE)
	. = ..()
	src.text = text
	src.is_error = is_error
