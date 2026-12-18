/// The signature of the thinking block the tests receive.
#define AI_API_TEST_THINKING_SIGNATURE "sig-abc123"
#define AI_API_TEST_THINKING_TEXT "Considering the request."

/// Checks that every request body asks for summarized adaptive thinking.
/datum/unit_test/ai_api_thinking_request

/datum/unit_test/ai_api_thinking_request/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	brain.history = list(list("role" = "user", "content" = list(list("type" = "text", "text" = "hello"))))
	var/list/body = brain.build_request_body(length(brain.history), list())
	var/list/thinking = body["thinking"]
	TEST_ASSERT(islist(thinking), "The request body must carry a thinking setting.")
	TEST_ASSERT_EQUAL(thinking["type"], "adaptive", "Thinking must be adaptive.")
	TEST_ASSERT_EQUAL(thinking["display"], "summarized", "The reasoning summary must be requested.")
	TEST_ASSERT(findtext(ai_api_json_encode(body), "\"thinking\":{\"type\":\"adaptive\",\"display\":\"summarized\"}"), "The encoded body must contain the thinking object.")

/// Checks that a thinking block is logged under its own kind and stays in history unchanged.
/datum/unit_test/ai_api_thinking_response

/datum/unit_test/ai_api_thinking_response/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	brain.history = list(list("role" = "user", "content" = list(list("type" = "text", "text" = "hi"))))
	brain.in_turn = TRUE
	var/list/thinking_block = list("type" = "thinking", "thinking" = AI_API_TEST_THINKING_TEXT, "signature" = AI_API_TEST_THINKING_SIGNATURE)
	var/list/response = list(
		"stop_reason" = AI_API_STOP_END_TURN,
		"content" = list(thinking_block, list("type" = "text", "text" = "Done.")),
	)
	var/list/entries_before = SSai_api.activity_log.get_recent(AI_API_ACTIVITY_LOG_CAP, AI_API_ACTIVITY_THINKING)
	brain.process_response(response)
	var/list/entries = SSai_api.activity_log.get_recent(AI_API_ACTIVITY_LOG_CAP, AI_API_ACTIVITY_THINKING)
	TEST_ASSERT_EQUAL(length(entries) - length(entries_before), 1, "The thinking block must be logged once under the thinking kind.")
	var/datum/ai_api_activity_entry/entry = entries[1]
	TEST_ASSERT_EQUAL(entry.text, AI_API_TEST_THINKING_TEXT, "The logged text must be the thinking summary.")
	var/list/stored = brain.history[2]["content"][1]
	TEST_ASSERT_EQUAL(stored["type"], "thinking", "The thinking block must stay first in the assistant message.")
	TEST_ASSERT_EQUAL(stored["thinking"], AI_API_TEST_THINKING_TEXT, "The thinking text must be kept unchanged.")
	TEST_ASSERT_EQUAL(stored["signature"], AI_API_TEST_THINKING_SIGNATURE, "The signature must be kept unchanged.")
	var/list/sent = brain.build_messages(length(brain.history), list(2))
	TEST_ASSERT(!sent[2]["content"][1]["cache_control"], "A thinking block must not receive a cache breakpoint.")
	TEST_ASSERT_EQUAL(sent[2]["content"][1]["signature"], AI_API_TEST_THINKING_SIGNATURE, "A built request must carry the thinking block unchanged.")

#undef AI_API_TEST_THINKING_SIGNATURE
#undef AI_API_TEST_THINKING_TEXT
