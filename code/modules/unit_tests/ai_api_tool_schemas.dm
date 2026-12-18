/// Checks that every tool definition encodes to a schema the API accepts.
/datum/unit_test/ai_api_tool_schemas

/datum/unit_test/ai_api_tool_schemas/Run()
	var/regex/valid_name = regex(@"^[a-zA-Z0-9_-]{1,64}$")
	for(var/tool_type in subtypesof(/datum/ai_api_tool))
		var/datum/ai_api_tool/tool = allocate(tool_type)
		if(!tool.name)
			continue // Abstract bases have no name and are never offered.
		var/list/definition = tool.get_definition()
		TEST_ASSERT(valid_name.Find(definition["name"]), "[tool_type] has a name the API rejects: [definition["name"]]")
		var/list/schema = definition["input_schema"]
		if(!schema)
			continue // Anthropic's built-in tools, such as memory, have no schema of their own.
		TEST_ASSERT(length(definition["description"]), "[tool_type] has no description.")
		var/encoded = json_encode(schema)
		TEST_ASSERT_EQUAL(schema["type"], "object", "[tool_type] must have an object input schema.")
		// json_encode writes an empty list as [], and the API rejects the whole request for it.
		TEST_ASSERT(!findtext(encoded, "\"properties\":\[]"), "[tool_type] encodes its properties as an empty array: [encoded]")

/// Checks that the request encoder turns the values BYOND cannot express into what the API expects.
/datum/unit_test/ai_api_json_encode

/datum/unit_test/ai_api_json_encode/Run()
	var/list/tool_use = list("type" = "tool_use", "input" = list())
	TEST_ASSERT_EQUAL(ai_api_json_encode(tool_use), "{\"type\":\"tool_use\",\"input\":{}}", "A tool call without arguments must encode its input as an object.")
	var/list/tool_result = list("is_error" = TRUE)
	TEST_ASSERT_EQUAL(ai_api_json_encode(tool_result), "{\"is_error\":true}", "is_error must encode as a JSON boolean.")
