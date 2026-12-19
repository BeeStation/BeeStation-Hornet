/**
 * The game's own test of a job's done_when. The model names a kind and a target when it opens the job, and the game
 * looks at the target on the job timer and closes the job itself.
 *
 * To add a kind: make a subtype with a kind, set it up in setup(), answer in get_state(), and list it in
 * ai_api_job_check_kinds(). The model's text is only ever compared with names the game holds.
 */
/datum/ai_api_job_check
	/// The name the model uses for the kind.
	var/kind
	/// One line of usage, shown when the input is wrong.
	var/help
	/// The target as the model sees it, safe to put in text. Set by setup().
	var/label = ""
	/// Ticks of world.time between two runs.
	var/interval = AI_API_JOB_GAME_CHECK_INTERVAL
	/// world.time at which the check runs next.
	var/next_run = 0
	/// Where things stand, for the pings. Empty if the check has nothing to say.
	var/status_text = ""

/// Returns the kinds of check by name. Built from our own types, never from the model's text.
/proc/ai_api_job_check_kinds()
	var/static/list/kinds = list(
		AI_API_JOB_CHECK_SLEEPER = /datum/ai_api_job_check/person/in_sleeper,
		AI_API_JOB_CHECK_HEALTH = /datum/ai_api_job_check/person/health_above,
		AI_API_JOB_CHECK_POWER = /datum/ai_api_job_check/area_powered,
		AI_API_JOB_CHECK_BOLTED = /datum/ai_api_job_check/door_bolted,
		AI_API_JOB_CHECK_SUPERMATTER = /datum/ai_api_job_check/supermatter_checklist_done,
	)
	return kinds

/// Returns a new check of the kind, or null if there is no such kind.
/proc/ai_api_make_job_check(kind)
	var/check_type = ai_api_job_check_kinds()[kind]
	return check_type ? new check_type : null

/// Checks the model's input for the check and starts watching its target. Returns null on success, or the reason it cannot. input is untrusted.
/datum/ai_api_job_check/proc/setup(datum/ai_api_tool/tool, datum/ai_api_brain/silicon/brain, list/input)
	return "This kind of check is not implemented."

/// Returns AI_API_CHECK_MET, AI_API_CHECK_PENDING or AI_API_CHECK_GONE.
/datum/ai_api_job_check/proc/get_state()
	return AI_API_CHECK_PENDING

/// Returns what the game found when the check was met, for the close event.
/datum/ai_api_job_check/proc/get_met_text()
	return "The condition holds."

/// Returns what to tell the model when the target no longer exists.
/datum/ai_api_job_check/proc/get_gone_text()
	return "What this check watched no longer exists."

/// Returns the state of the check if it is due, else AI_API_CHECK_PENDING. Sets the next run.
/datum/ai_api_job_check/proc/run_if_due()
	if(world.time < next_run)
		return AI_API_CHECK_PENDING
	next_run = world.time + interval
	return get_state()

/// Returns the text argument of the check, or null if it is missing or too long.
/datum/ai_api_job_check/proc/get_target_text(datum/ai_api_tool/tool, list/input)
	return tool.get_text_arg(input, "target", AI_API_JOB_MAX_TARGET)

/// Returns the sentence an error ends with when the target is missing.
/datum/ai_api_job_check/proc/missing_target_text(datum/ai_api_tool/tool, list/input)
	return "check target: [tool.describe_text_arg_problem(input, "target", AI_API_JOB_MAX_TARGET)] Usage: [help]"
