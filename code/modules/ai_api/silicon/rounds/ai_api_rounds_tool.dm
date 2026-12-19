/// Lets the AI change how often it gets the rounds digest, or turn it off.
/datum/ai_api_tool/rounds
	name = "rounds"
	description = "Rounds digest: hurt crew, supermatter, new alarms, idle cyborgs, only on change. interval_seconds 60-900 sets it; off true stops it."

/datum/ai_api_tool/rounds/build_input_schema()
	return make_schema(list(
		"interval_seconds" = number_property("Seconds between digests.", AI_API_ROUNDS_MIN_SECONDS, AI_API_ROUNDS_MAX_SECONDS),
		"off" = list("type" = "boolean", "description" = "True turns the digest off."),
	))

/datum/ai_api_tool/rounds/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/ai/ai_brain = brain
	if(!istype(ai_brain))
		return error("Only the AI gets the rounds digest.")
	var/turn_off = get_bool_arg(input, "off", FALSE)
	if(isnull(turn_off))
		return error("off must be true or false. Usage: rounds with interval_seconds from [AI_API_ROUNDS_MIN_SECONDS] to [AI_API_ROUNDS_MAX_SECONDS], or off true.")
	if(turn_off)
		ai_brain.set_rounds_interval(0)
		return success(ai_brain.describe_rounds_setting())
	if(isnull(input?["interval_seconds"]))
		return success(ai_brain.describe_rounds_setting())
	var/seconds = get_number_arg(input, "interval_seconds", AI_API_ROUNDS_MIN_SECONDS, AI_API_ROUNDS_MAX_SECONDS)
	if(isnull(seconds))
		return error("interval_seconds must be a number from [AI_API_ROUNDS_MIN_SECONDS] to [AI_API_ROUNDS_MAX_SECONDS]. Usage: rounds with interval_seconds, or off true.")
	ai_brain.set_rounds_interval(round(seconds) * 10)
	return success(ai_brain.describe_rounds_setting())
