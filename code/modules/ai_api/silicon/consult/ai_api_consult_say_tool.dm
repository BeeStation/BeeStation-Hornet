/// World time before which a bot may not use say_deadchat again, by brain.
GLOBAL_LIST_EMPTY(ai_api_consult_next_say)

/// Lets the AI or a cyborg talk to the ghosts in deadchat without waiting: answer them, follow up, or share what it is thinking.
/datum/ai_api_tool/silicon_speech/say_deadchat
	name = "say_deadchat"
	description = "Say something to the ghosts in deadchat, no wait. Their talk then reaches you for 3 minutes. Skill: consult_deadchat."

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/say_deadchat/build_input_schema()
	return make_schema(list("message" = text_property("What to say to deadchat.", AI_API_CONSULT_MAX_QUESTION)), list("message"))

/datum/ai_api_tool/silicon_speech/say_deadchat/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/silicon/silicon_brain = get_silicon_brain(brain)
	if(!silicon_brain)
		return error("You are not playing a silicon body, so you cannot talk to deadchat.")
	if(!CONFIG_GET(flag/ai_api_ask_deadchat))
		return error("An admin has turned off talking to deadchat on this server.")
	var/message = get_text_arg(input, "message", AI_API_CONSULT_MAX_QUESTION)
	if(!message)
		return error("Nothing was said: [describe_text_arg_problem(input, "message", AI_API_CONSULT_MAX_QUESTION)] Give a short message.")
	if(CHAT_FILTER_CHECK(message))
		return error("Nothing was said: your message contains words the server filters. Reword it without them.")
	var/next_allowed = GLOB.ai_api_consult_next_say[silicon_brain]
	if(next_allowed > world.time)
		return error("You spoke in deadchat a moment ago. Try again in [DisplayTimeText(next_allowed - world.time)].")
	GLOB.ai_api_consult_next_say[silicon_brain] = world.time + AI_API_CONSULT_SAY_COOLDOWN
	var/mob/living/silicon/speaker = silicon_brain.pawn
	deadchat_broadcast(" says to deadchat: [html_encode(message)]", span_name("[speaker.real_name]"), speaker)
	log_say(silicon_brain, "deadchat", message)
	ai_api_consult_start_conversation(silicon_brain)
	return success("Said in deadchat. What ghosts say back reaches you for the next [DisplayTimeText(AI_API_CONSULT_CONVERSATION_WINDOW)], in batches.")
