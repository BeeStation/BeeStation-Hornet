// The until argument of cyborg_engage and cyborg_fire_at: until=dead only with a kill mission.

/// Returns the schema of the until argument.
/datum/ai_api_tool/borg_action/proc/make_until_schema()
	return choice_property("down (default) or dead. dead needs a kill mission from your AI.", AI_API_UNTIL_OPTIONS)

/// Returns the until argument as AI_API_UNTIL_*, or an error result if it is wrong or asks for dead without a kill mission.
/datum/ai_api_tool/borg_action/proc/get_until(mob/living/silicon/robot/borg, list/input)
	if(isnull(input["until"]))
		return AI_API_UNTIL_DOWN
	var/until = get_choice_arg(input, "until", AI_API_UNTIL_OPTIONS)
	if(!until)
		return error("until must be [AI_API_UNTIL_DOWN] (the default) or [AI_API_UNTIL_DEAD], not [echo_text(input["until"])].")
	if(until == AI_API_UNTIL_DEAD && !ai_api_mission_borg_may_kill(borg))
		return error("until=dead needs a kill mission from your AI. Without one, leave until out: you stop when the target is down. Ask your AI on Binary if you think you need it.")
	return until

/// Returns an error result if until=dead names someone your kill mission is not against, or null if it is fine.
/datum/ai_api_tool/borg_action/proc/check_kill_target(mob/living/silicon/robot/borg, atom/target, until, target_name)
	if(until != AI_API_UNTIL_DEAD || ai_api_mission_borg_may_kill(borg, target))
		return null
	return error("Your kill mission is not against [target_name], so until=dead is refused. Leave until out, or name your mission's target.")
