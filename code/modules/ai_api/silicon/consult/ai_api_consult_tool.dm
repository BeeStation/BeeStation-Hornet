/// Lets the AI or a cyborg put a question to the ghosts in deadchat and hear their answers.
/datum/ai_api_tool/silicon_speech/ask_deadchat
	name = "ask_deadchat"
	description = "Ask the ghosts in deadchat. Replies come later as one event. Use it regularly. Skill: consult_deadchat."

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/ask_deadchat/build_input_schema()
	return make_schema(
		list(
			"question" = text_property("A short question, ideally with clear options.", AI_API_CONSULT_MAX_QUESTION),
			"wait" = number_property("Seconds to wait for replies, 30 to 180. Default 90.", AI_API_CONSULT_MIN_WAIT, AI_API_CONSULT_MAX_WAIT),
			"retry_after" = number_property("Seconds, 60-900: ask again then if nobody answered.", AI_API_CONSULT_MIN_RETRY, AI_API_CONSULT_MAX_RETRY),
		),
		list("question"),
	)

/datum/ai_api_tool/silicon_speech/ask_deadchat/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/silicon/silicon_brain = get_silicon_brain(brain)
	if(!silicon_brain)
		return error("You are not playing a silicon body, so you cannot ask deadchat.")
	if(!CONFIG_GET(flag/ai_api_ask_deadchat))
		return error("An admin has turned off asking deadchat on this server.")
	var/question = get_text_arg(input, "question", AI_API_CONSULT_MAX_QUESTION)
	if(!question)
		return error("No question was asked: [describe_text_arg_problem(input, "question", AI_API_CONSULT_MAX_QUESTION)] Give a short question with clear options.")
	var/wait = isnull(input?["wait"]) ? AI_API_CONSULT_DEFAULT_WAIT : get_number_arg(input, "wait", AI_API_CONSULT_MIN_WAIT, AI_API_CONSULT_MAX_WAIT)
	if(isnull(wait))
		return error("wait must be a number of seconds from [AI_API_CONSULT_MIN_WAIT] to [AI_API_CONSULT_MAX_WAIT], got [echo_text(input?["wait"])].")
	var/retry_after = get_number_arg(input, "retry_after", AI_API_CONSULT_MIN_RETRY, AI_API_CONSULT_MAX_RETRY)
	if(!isnull(input?["retry_after"]) && isnull(retry_after))
		return error("retry_after must be a number of seconds from [AI_API_CONSULT_MIN_RETRY] to [AI_API_CONSULT_MAX_RETRY], got [echo_text(input?["retry_after"])].")
	if(CHAT_FILTER_CHECK(question))
		return error("Nothing was asked: your question contains words the server filters. Reword it without them.")
	var/problem = get_ask_problem(silicon_brain)
	if(problem)
		return error(problem)
	log_say(silicon_brain, "deadchat question", question)
	return success(ai_api_consult_post(silicon_brain, question, wait, retry_after))

/// Returns why the silicon may not ask deadchat now, or null if it may.
/datum/ai_api_tool/silicon_speech/ask_deadchat/proc/get_ask_problem(datum/ai_api_brain/silicon/silicon_brain)
	if(GLOB.ai_api_consult_requests[silicon_brain])
		return "You already have a question open in deadchat. Wait for its replies."
	var/next_allowed = GLOB.ai_api_consult_next_allowed[silicon_brain]
	if(next_allowed > world.time)
		return "You asked deadchat recently. Try again in [DisplayTimeText(next_allowed - world.time)]."
	return null
