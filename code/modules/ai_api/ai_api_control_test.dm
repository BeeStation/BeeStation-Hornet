/// Parameters of the owner's test request.
#define AI_API_CONTROL_TEST_MAX_TOKENS 16
#define AI_API_CONTROL_TEST_PROMPT "Reply with the single word OK."
#define AI_API_CONTROL_TEST_SOURCE "test request"

/// Sends a tiny request to the configured endpoint and reports the outcome back through a callback.
/datum/ai_api_control_menu/proc/send_test_request(client/user)
	if(!SSai_api.has_api_key())
		to_chat(user, span_warning("No API key is set."), confidential = TRUE)
		return
	var/list/body = list(
		"model" = SSai_api.model,
		"max_tokens" = AI_API_CONTROL_TEST_MAX_TOKENS,
		"messages" = list(list("role" = "user", "content" = AI_API_CONTROL_TEST_PROMPT)),
	)
	var/datum/callback/on_complete = CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_test_request_done), user_ckey)
	if(!SSai_api.send_request(body, on_complete, AI_API_CONTROL_TEST_SOURCE))
		to_chat(user, span_warning("The request was not sent (the API is disabled, killed, or has no key)."), confidential = TRUE)
		return
	SSai_api.log_activity(AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_CONTROL, "[key_name(user)] sent a test request.")
	to_chat(user, span_notice("Test request sent, waiting for a response."), confidential = TRUE)

/// Callback for the test request. Looks the client up by ckey so a disconnect is harmless.
/proc/ai_api_test_request_done(target_ckey, datum/ai_api_request/request)
	if(!request)
		return
	SSai_api.log_activity(AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_CONTROL, "Test request finished with status [request.status_code || "none"][request.error ? ": [request.error]" : ""].")
	var/client/target = GLOB.directory[target_ckey]
	if(!target)
		return
	if(request.error)
		to_chat(target, span_warning("Test request failed (status [request.status_code || "none"]): [html_encode(request.error)]"), confidential = TRUE)
		return
	var/reply = ""
	var/list/response = request.response
	if(islist(response) && islist(response["content"]))
		for(var/list/block in response["content"])
			if(block["type"] == "text")
				reply += "[block["text"]]"
	to_chat(target, span_notice("Test request succeeded (status [request.status_code]). Reply: \"[html_encode(reply)]\". Cost: $[round(request.cost, 0.000001)]"), confidential = TRUE)

#undef AI_API_CONTROL_TEST_MAX_TOKENS
#undef AI_API_CONTROL_TEST_PROMPT
#undef AI_API_CONTROL_TEST_SOURCE
