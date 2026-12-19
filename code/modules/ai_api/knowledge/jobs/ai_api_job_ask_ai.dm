/// A cyborg's way to reach its AI: when completely stuck, or to have it search the whole station. It arrives at normal priority.
/datum/ai_api_tool/ask_ai
	name = "ask_ai"
	description = "Ask your AI for help: say what blocks you, search station-wide, or law_question if unsure how your laws apply."

/datum/ai_api_tool/ask_ai/build_input_schema()
	return make_schema(list(
		"reason" = text_property("What is blocking you and what you need.", AI_API_JOB_MAX_NOTE),
		"search" = text_property("Instead: what to find station-wide, e.g. full nitrogen canister.", AI_API_SEARCH_MAX_QUERY_LENGTH),
		"law_question" = text_property("Instead: how your laws apply to something. Your AI answers.", AI_API_PLANNER_LINK_MAX_QUESTION_LENGTH),
		"kind" = choice_property("With search: what sort of thing. machine covers canisters.", AI_API_SEARCH_KINDS),
	))

/datum/ai_api_tool/ask_ai/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/robot = brain.pawn
	if(!istype(robot))
		return error("Only cyborgs can ask their AI.")
	var/search = get_text_arg(input, "search", AI_API_SEARCH_MAX_QUERY_LENGTH)
	var/reason = get_text_arg(input, "reason", AI_API_JOB_MAX_NOTE)
	var/law_question = get_text_arg(input, "law_question", AI_API_PLANNER_LINK_MAX_QUESTION_LENGTH)
	if(law_question)
		return ask_law_question(brain, robot, law_question)
	if(!search && !reason)
		return error("Not sent: give reason (what blocks you), search (what to find station-wide) or law_question (how your laws apply). [describe_text_arg_problem(input, "reason", AI_API_JOB_MAX_NOTE)]")
	var/mob/living/silicon/ai/ai = robot.connected_ai
	if(!ai || ai.stat == DEAD)
		return error("You have no working AI to ask. Do what you can yourself, or say it on the radio.")
	var/message = search ? describe_search_request(robot, search, get_choice_arg(input, "kind", AI_API_SEARCH_KINDS)) : "[robot.real_name] is stuck and asks for help[get_job_tags(brain)]: [reason]"
	var/datum/ai_api_brain/ai/ai_brain = ai.ai_api_brain
	if(ai_brain)
		ai_brain.queue_event(AI_API_EVENT_ASK_AI, message)
		return success(search ? "Your AI was asked to search. Its answer comes on Binary: carry on with other work until then." : "Your AI was told. Carry on with what you can do.")
	ai_api_binary_send(robot, search ? "Please search the whole station for: [ai_api_display_name(search)]. Tell me where it is." : reason, list())
	return success("Your AI is a player: your message was posted in Binary for them. Carry on with what you can do.")

/// Returns the event text that tells the AI to search for the cyborg and answer it on Binary.
/datum/ai_api_tool/ask_ai/proc/describe_search_request(mob/living/silicon/robot/robot, search, kind)
	return "[robot.real_name] cannot find \"[ai_api_display_name(search)]\"[kind ? " (kind [kind])" : ""] near it and asks you to search the whole station. Run camera_search for it (skill camera_search), then send [robot.real_name] the result on Binary with coordinates, or say it was not found."

/// Returns " (jobs #J1, #J2)" for the jobs the cyborg was given, or "".
/datum/ai_api_tool/ask_ai/proc/get_job_tags(datum/ai_api_brain/silicon/brain)
	var/list/tags = list()
	for(var/datum/ai_api_job/job as anything in brain.get_jobs().jobs)
		if(job.is_delegated())
			tags += job.get_tag()
	return length(tags) ? " (on [tags.Join(", ")])" : ""
