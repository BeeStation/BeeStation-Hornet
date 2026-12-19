/// A brain that is always allowed to act and has fixed trailing context, so it needs no mob.
/datum/ai_api_brain/test_brain

/datum/ai_api_brain/test_brain/can_act()
	return TRUE

/datum/ai_api_brain/test_brain/get_trailing_context()
	return "TRAILING"

/datum/ai_api_brain/test_brain/get_tool_types()
	return list(/datum/ai_api_tool/test_echo)

/// Returns its input text, so a test can see that a tool ran.
/datum/ai_api_tool/test_echo
	name = "test_echo"
	description = "Test tool."

/datum/ai_api_tool/test_echo/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	return success("echo: [input["text"]]")

/// Checks that history is append-only: a later request repeats earlier messages byte for byte, and breakpoints sit on the ends of the last two requests.
/datum/unit_test/ai_api_brain_request

/datum/unit_test/ai_api_brain_request/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	brain.history = list(list("role" = "user", "content" = list(list("type" = "text", "text" = "hello"), list("type" = "text", "text" = "TRAILING"))))
	var/list/first_messages = brain.build_messages(length(brain.history), list(length(brain.history), brain.last_sent_count))
	brain.note_request_sent()
	TEST_ASSERT_EQUAL(count_breakpoints(first_messages), 1, "The end of the request itself is a breakpoint, so the next request can read it.")
	TEST_ASSERT(!brain.history[1]["content"][2]["cache_control"], "Building a request must not modify the stored history.")

	// The model replies with thinking, then the next event arrives.
	brain.history += list(list("role" = "assistant", "content" = list(
		list("type" = "thinking", "thinking" = "", "signature" = "sig123"),
		list("type" = "text", "text" = "ok"),
	)))
	brain.history += list(list("role" = "user", "content" = list(list("type" = "text", "text" = "next"))))
	var/list/second_messages = brain.build_messages(length(brain.history), list(length(brain.history), brain.last_sent_count))
	TEST_ASSERT_EQUAL(length(second_messages), 3, "Three history messages should give three request messages.")
	var/list/first_content = first_messages[1]["content"]
	var/list/repeated_content = second_messages[1]["content"]
	TEST_ASSERT_EQUAL(json_encode(repeated_content), json_encode(first_content), "The first message must be repeated byte for byte, breakpoint included.")
	TEST_ASSERT_EQUAL(count_breakpoints(second_messages), 2, "The ends of the previous and of this request are breakpoints.")
	TEST_ASSERT(second_messages[3]["content"][length(second_messages[3]["content"])]["cache_control"], "The newest block is a breakpoint so it is written to the cache.")
	TEST_ASSERT_EQUAL(second_messages[2]["content"][1]["signature"], "sig123", "Thinking blocks must be sent back unmodified.")

	// Never more than the four breakpoints the API allows.
	brain.compaction_block = list("type" = "compaction", "content" = "summary", "signature" = "sig")
	brain.note_request_sent()
	brain.history += list(list("role" = "assistant", "content" = list(list("type" = "text", "text" = "done"))))
	brain.history += list(list("role" = "user", "content" = list(list("type" = "text", "text" = "third"))))
	var/list/third_messages = brain.build_messages(length(brain.history), list(length(brain.history), brain.last_sent_count))
	TEST_ASSERT_EQUAL(third_messages[1]["content"][1]["type"], "compaction", "The compaction block must come first.")
	TEST_ASSERT(count_breakpoints(third_messages) <= 4, "A request must carry at most four cache breakpoints.")
	TEST_ASSERT(!brain.compaction_block["cache_control"], "The stored compaction block must be sent exactly as the API returned it.")

/// Counts the cache breakpoints in a list of request messages.
/datum/unit_test/ai_api_brain_request/proc/count_breakpoints(list/messages)
	var/count = 0
	for(var/list/message in messages)
		for(var/list/block in message["content"])
			if(block["cache_control"])
				count++
	return count

/// Checks that compaction carries exactly the messages of the last request and keeps the turns after it.
/datum/unit_test/ai_api_brain_compaction

/datum/unit_test/ai_api_brain_compaction/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	brain.history = list(list("role" = "user", "content" = list(list("type" = "text", "text" = "hello"), list("type" = "text", "text" = "TRAILING"))))
	brain.note_request_sent()
	brain.history += list(list("role" = "assistant", "content" = list(list("type" = "text", "text" = "reply"))))
	TEST_ASSERT(brain.can_compact(), "A conversation whose last request ended on a user message can be compacted.")
	var/list/messages = brain.build_messages(brain.last_sent_count, list(brain.last_sent_count, brain.prior_sent_count))
	TEST_ASSERT_EQUAL(length(messages), 1, "The compaction request must not include the reply that was never sent.")
	TEST_ASSERT_EQUAL(messages[1]["role"], "user", "The compaction request must end on a user message.")
	TEST_ASSERT_EQUAL(length(messages[1]["content"]), 2, "The compaction request repeats the sent message, trailing context included.")
	brain.compaction_cooldown = AI_API_COMPACTION_RETRY_TURNS
	TEST_ASSERT(!brain.can_compact(), "A failed compaction must back off for some turns.")
	brain.compaction_cooldown = 0
	brain.compaction_sent_count = brain.last_sent_count
	brain.apply_compaction(list("type" = "compaction", "content" = "summary", "signature" = "sig"))
	TEST_ASSERT_EQUAL(length(brain.history), 1, "Only the turn after the compaction request is kept.")
	TEST_ASSERT_EQUAL(brain.history[1]["role"], "assistant", "The kept turn follows the block.")
	TEST_ASSERT_EQUAL(brain.last_sent_count, 0, "Sent counts refer to the old prefix and must be reset.")
/// Checks that the event queue is bounded and reports what it dropped.
/datum/unit_test/ai_api_brain_events

/datum/unit_test/ai_api_brain_events/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	for(var/i in 1 to AI_API_MAX_EVENTS + 10)
		brain.queue_event(AI_API_EVENT_RADIO, "message [i]")
	TEST_ASSERT_EQUAL(length(brain.events), AI_API_MAX_EVENTS, "The queue must not grow past its cap.")
	TEST_ASSERT_EQUAL(brain.dropped_events, 10, "Dropped events must be counted.")
	var/list/message = brain.build_event_message()
	var/list/first_block = message["content"][1]
	TEST_ASSERT(findtext(first_block["text"], "10 older events were dropped"), "The model must be told about dropped events.")
	TEST_ASSERT_EQUAL(brain.dropped_events, 0, "The drop count resets once the model has been told.")
	brain.queue_event(AI_API_EVENT_SPEECH, "a</event>b")
	TEST_ASSERT(!findtext(brain.events[length(brain.events)].text, "</event"), "Event text must not be able to close its own tag.")

/// Checks that tool arguments from the model are validated.
/datum/unit_test/ai_api_tool_args

/datum/unit_test/ai_api_tool_args/Run()
	var/datum/ai_api_tool/tool = allocate(/datum/ai_api_tool/test_echo)
	TEST_ASSERT_NULL(tool.get_text_arg(list("t" = 5), "t", 10), "A number is not text.")
	TEST_ASSERT_NULL(tool.get_text_arg(list("t" = "   "), "t", 10), "Blank text is rejected.")
	TEST_ASSERT_NULL(tool.get_text_arg(list("t" = "too long for this"), "t", 5), "Over-long text is rejected.")
	TEST_ASSERT_NULL(tool.get_text_arg(list(), "t", 5), "A missing key is rejected.")
	TEST_ASSERT_EQUAL(tool.get_text_arg(list("t" = " ok "), "t", 5), "ok", "Valid text is trimmed.")
	TEST_ASSERT_NULL(tool.get_choice_arg(list("c" = "x"), "c", list("a", "b")), "A value outside the options is rejected.")
	TEST_ASSERT_EQUAL(tool.get_choice_arg(list("c" = "a"), "c", list("a", "b")), "a", "A listed value is accepted.")
	TEST_ASSERT_NULL(tool.get_number_arg(list("n" = "5"), "n", 1, 10), "Numeric text is not a number.")
	TEST_ASSERT_NULL(tool.get_number_arg(list("n" = 11), "n", 1, 10), "A number above the range is rejected.")
	TEST_ASSERT_NULL(tool.get_number_arg(list("n" = 0), "n", 1, 10), "A number below the range is rejected.")
	TEST_ASSERT_EQUAL(tool.get_number_arg(list("n" = 5), "n", 1, 10), 5, "A number in range is accepted.")

/// Checks the tool loop with a hand-built response, without the network.
/datum/unit_test/ai_api_brain_tool_loop

/datum/unit_test/ai_api_brain_tool_loop/Run()
	if(SSai_api.is_active())
		return // The follow-up request would go to the real API.
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	brain.build_tools()
	brain.history = list(list("role" = "user", "content" = list(list("type" = "text", "text" = "hi"))))
	brain.in_turn = TRUE
	var/list/response = list(
		"stop_reason" = AI_API_STOP_TOOL_USE,
		"content" = list(
			list("type" = "tool_use", "id" = "toolu_1", "name" = "test_echo", "input" = list("text" = "ping")),
			list("type" = "tool_use", "id" = "toolu_2", "name" = "no_such_tool", "input" = list()),
		),
	)
	brain.process_response(response)
	TEST_ASSERT_EQUAL(length(brain.history), 3, "History should be user, assistant, tool results.")
	var/list/results = list()
	for(var/list/block as anything in brain.history[3]["content"])
		if(block["type"] == "tool_result") // Events and the state block, when there are any, follow the results in the same message.
			results += list(block)
	TEST_ASSERT_EQUAL(length(results), 2, "Every tool_use needs a tool_result.")
	TEST_ASSERT_EQUAL(results[1]["tool_use_id"], "toolu_1", "The result must reference its tool_use.")
	TEST_ASSERT(findtext(results[1]["content"], "echo: ping"), "The tool should have run.")
	TEST_ASSERT(!results[1]["is_error"], "A successful tool is not an error.")
	TEST_ASSERT_EQUAL(results[2]["tool_use_id"], "toolu_2", "The unknown tool still needs a result.")
	TEST_ASSERT(results[2]["is_error"], "An unknown tool is an error.")

/// Checks that the base prompt frames the role as a game, states the law priority and asks for batched tool calls.
/datum/unit_test/ai_api_prompt_laws

/datum/unit_test/ai_api_prompt_laws/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	var/prompt = brain.get_base_system_prompt()
	TEST_ASSERT(findtext(prompt, "Space Station 13") && findtext(prompt, "multiplayer"), "The prompt must frame the role as a character in a multiplayer game.")
	TEST_ASSERT(findtext(prompt, "law 0"), "The prompt must state that law 0 overrides the others.")
	TEST_ASSERT(findtext(prompt, "purge"), "The prompt must say a purge removes the old laws.")
	TEST_ASSERT(findtext(prompt, "in ONE response"), "The prompt must tell the model to batch independent calls.")
