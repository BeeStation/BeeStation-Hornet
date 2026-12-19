/// A cyborg's way to reach its AI when it is completely stuck. It arrives at normal priority.
/datum/ai_api_tool/ask_ai
	name = "ask_ai"
	description = "Ask your AI for help when completely stuck on a job. Say what blocks you. Do as much as you can first."

/datum/ai_api_tool/ask_ai/build_input_schema()
	return make_schema(list(
		"reason" = text_property("What is blocking you and what you need.", AI_API_JOB_MAX_NOTE),
	), list("reason"))

/datum/ai_api_tool/ask_ai/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/robot = brain.pawn
	if(!istype(robot))
		return error("Only cyborgs can ask their AI.")
	var/reason = get_text_arg(input, "reason", AI_API_JOB_MAX_NOTE)
	if(!reason)
		return error("Not sent: [describe_text_arg_problem(input, "reason", AI_API_JOB_MAX_NOTE)] Say what blocks you.")
	var/mob/living/silicon/ai/ai = robot.connected_ai
	if(!ai || ai.stat == DEAD)
		return error("You have no working AI to ask. Do what you can yourself, or say it on the radio.")
	var/datum/ai_api_brain/ai/ai_brain = ai.ai_api_brain
	if(ai_brain)
		ai_brain.queue_event(AI_API_EVENT_ASK_AI, "[robot.real_name] is stuck and asks for help[get_job_tags(brain)]: [reason]")
		return success("Your AI was told. Carry on with what you can do.")
	ai_api_binary_send(robot, reason, list())
	return success("Your AI is a player: your message was posted in Binary for them. Carry on with what you can do.")

/// Returns " (jobs #J1, #J2)" for the jobs the cyborg was given, or "".
/datum/ai_api_tool/ask_ai/proc/get_job_tags(datum/ai_api_brain/silicon/brain)
	var/list/tags = list()
	for(var/datum/ai_api_job/job as anything in brain.get_jobs().jobs)
		if(job.is_delegated())
			tags += job.get_tag()
	return length(tags) ? " (on [tags.Join(", ")])" : ""
