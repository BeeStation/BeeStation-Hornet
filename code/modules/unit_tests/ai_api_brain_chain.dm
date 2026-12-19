/// Returns a tool_result block with the given id.
/proc/ai_api_test_tool_result(tool_use_id)
	return list("type" = "tool_result", "tool_use_id" = tool_use_id, "content" = "done")

/// Returns a model response that calls test_echo once.
/proc/ai_api_test_tool_response()
	return list(
		"stop_reason" = AI_API_STOP_TOOL_USE,
		"content" = list(list("type" = "tool_use", "id" = "toolu_1", "name" = "test_echo", "input" = list("text" = "ping"))),
	)

/// Checks that events queued during a chain join the next request after the tool results, never inside one.
/datum/unit_test/ai_api_brain_chain_events

/datum/unit_test/ai_api_brain_chain_events/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	brain.queue_event(AI_API_EVENT_RADIO, "hello there")
	var/list/message = brain.build_chain_message(list(ai_api_test_tool_result("toolu_1")))
	var/list/blocks = message["content"]
	TEST_ASSERT_EQUAL(message["role"], "user", "The chain message must be a user message.")
	TEST_ASSERT_EQUAL(length(blocks), 3, "Tool result, event and state block expected.")
	TEST_ASSERT_EQUAL(blocks[1]["type"], "tool_result", "The tool results must come first.")
	TEST_ASSERT(findtext(blocks[2]["text"], "hello there"), "The event must follow the last tool result as its own text block.")
	TEST_ASSERT_EQUAL(blocks[3]["text"], "TRAILING", "The laws and state follow the events.")
	TEST_ASSERT(!findtext(blocks[1]["content"], "hello there"), "Events must never be placed inside a tool_result.")
	TEST_ASSERT_EQUAL(length(brain.events), 0, "The events were handed to the model.")
	var/list/quiet = brain.build_chain_message(list(ai_api_test_tool_result("toolu_2")))
	TEST_ASSERT_EQUAL(length(quiet["content"]), 1, "Without new events only the tool results are sent: no state block after every result.")

/// Checks that two consecutive requests of a chain share the same history prefix and that an end_turn response with queued events carries on.
/datum/unit_test/ai_api_brain_chain_prefix

/datum/unit_test/ai_api_brain_chain_prefix/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	brain.queue_event(AI_API_EVENT_RADIO, "start")
	brain.history += list(brain.build_event_message())
	var/list/first_body = brain.build_request_body(length(brain.history), list(length(brain.history), brain.last_sent_count))
	brain.note_request_sent()
	var/first_count = length(brain.history)
	var/list/first_messages = first_body["messages"]
	var/list/first_prefix = first_messages.Copy()

	brain.history += list(list("role" = "assistant", "content" = list(list("type" = "tool_use", "id" = "toolu_1", "name" = "test_echo", "input" = list()))))
	brain.queue_event(AI_API_EVENT_SPEECH, "arrived while the tool ran")
	brain.history += list(brain.build_chain_message(list(ai_api_test_tool_result("toolu_1"))))
	var/list/second_body = brain.build_request_body(length(brain.history), list(length(brain.history), brain.last_sent_count))
	var/list/second_messages = second_body["messages"]
	var/list/second_prefix = second_messages.Copy(1, first_count + 1)
	TEST_ASSERT_EQUAL(json_encode(second_prefix), json_encode(first_prefix), "The messages of the first request must be repeated byte for byte.")
	TEST_ASSERT_EQUAL(json_encode(second_body["tools"]), json_encode(first_body["tools"]), "Tool definitions must not change within a chain.")
	TEST_ASSERT_EQUAL(json_encode(second_body["system"]), json_encode(first_body["system"]), "The system prompt must not change within a chain.")
	var/trailers = 0
	for(var/list/message as anything in second_body["messages"])
		for(var/list/block as anything in message["content"])
			if(block["text"] == "TRAILING")
				trailers++
	TEST_ASSERT_EQUAL(trailers, 2, "One state block per step that had events, kept in place afterwards.")

/// Checks that reaching the iteration limit tells the model to wrap up in the last user content, and that the effort is in the request.
/datum/unit_test/ai_api_brain_chain_limit

/datum/unit_test/ai_api_brain_chain_limit/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	var/list/message = brain.build_chain_message(list(ai_api_test_tool_result("toolu_1")), TRUE)
	var/list/blocks = message["content"]
	TEST_ASSERT_EQUAL(blocks[1]["type"], "tool_result", "The tool results still come first.")
	TEST_ASSERT(findtext(blocks[length(blocks)]["text"], "limit reached"), "The limit notice must be the last content of the message.")
	var/list/body = brain.build_request_body(0, list())
	TEST_ASSERT_EQUAL(body["output_config"]["effort"], CONFIG_GET(string/ai_api_effort), "The request must carry the configured effort.")
	if(SSai_api.is_active())
		return // The follow-up request would go to the real API.
	brain.build_tools()
	brain.history = list(list("role" = "user", "content" = list(list("type" = "text", "text" = "hi"))))
	brain.in_turn = TRUE
	brain.tool_iterations = brain.get_max_tool_iterations()
	brain.process_response(ai_api_test_tool_response())
	TEST_ASSERT_EQUAL(length(brain.history), 3, "The limit must not drop the tool results: user, assistant, results.")
	var/list/sent = brain.history[3]["content"]
	TEST_ASSERT(findtext(sent[length(sent)]["text"], "limit reached"), "The final request must tell the model the limit was hit.")
	TEST_ASSERT_EQUAL(sent[1]["type"], "tool_result", "The tool ran and its result is sent.")

/// Checks the cache hit rate: cache read / (input + cache read + cache write).
/datum/unit_test/ai_api_cache_hit_rate

/datum/unit_test/ai_api_cache_hit_rate/Run()
	var/datum/ai_api_pricing/pricing = SSai_api.pricing
	var/list/usage = list("input_tokens" = 100, "cache_read_input_tokens" = 800, "cache_creation_input_tokens" = 100, "output_tokens" = 50)
	TEST_ASSERT_EQUAL(pricing.get_cache_hit_percent(usage), 80, "800 of 1000 input tokens were read from the cache.")
	TEST_ASSERT_EQUAL(pricing.get_cache_hit_percent(list("output_tokens" = 5)), 0, "No input means a 0 percent rate, not a division by zero.")

/// A tool with a required and an optional argument and an enum, to check the usage line.
/datum/ai_api_tool/test_usage
	name = "test_usage"
	description = "Does a thing. More detail that must not be in the usage line."

/datum/ai_api_tool/test_usage/build_input_schema()
	return make_schema(list("target" = text_property("Where.", 20), "mode" = list("type" = "string", "enum" = list("fast", "slow"))), list("target"))

/datum/ai_api_tool/test_usage/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	return error(input["text"] || "Bad input.")

/// Checks that a failed tool result gets a usage line built from the schema, once.
/datum/unit_test/ai_api_tool_usage_line

/datum/unit_test/ai_api_tool_usage_line/Run()
	var/datum/ai_api_tool/test_usage/tool = allocate(/datum/ai_api_tool/test_usage)
	var/datum/ai_api_tool_result/failed = tool.execute(null, list())
	tool.add_usage_to_error(failed)
	TEST_ASSERT(findtext(failed.text, "Usage: test_usage(target: string, required; mode: fast|slow) - Does a thing."), "The usage line must list the arguments and the first sentence of the description: [failed.text]")
	TEST_ASSERT(!findtext(failed.text, "More detail"), "Only the first sentence of the description is used.")
	var/length_before = length(failed.text)
	tool.add_usage_to_error(failed)
	TEST_ASSERT_EQUAL(length(failed.text), length_before, "The usage line must not be added twice.")
	var/datum/ai_api_tool_result/has_usage = tool.error("Bad. Usage: something")
	tool.add_usage_to_error(has_usage)
	TEST_ASSERT_EQUAL(has_usage.text, "Bad. Usage: something", "An error that already has a usage line is left alone.")
	var/datum/ai_api_tool_result/fine = tool.success("ok")
	tool.add_usage_to_error(fine)
	TEST_ASSERT_EQUAL(fine.text, "ok", "Successful results are not changed.")
	TEST_ASSERT(length(tool.get_usage_line()) <= AI_API_USAGE_LINE_MAX_LENGTH, "The usage line is capped.")
