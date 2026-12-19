/**
 * What a silicon contributes to the shared sight, control and interface tools.
 *
 * The tools ask the viewer instead of assuming an AI, so a cyborg can reuse them with its own rules.
 * The base procs refuse, so a kind of silicon that does not override them can use nothing.
 */

/// Returns why this silicon cannot see and use the station's systems now, or null if it can. need_eye is also true for tools that look.
/mob/living/silicon/proc/ai_api_problem(need_eye = TRUE)
	return "You cannot use that kind of sense."

/// Returns why this silicon cannot click things now, or null if it can. A refusal that is only about speed says how long to wait.
/mob/living/silicon/proc/ai_api_control_problem(need_eye = TRUE)
	return "You cannot use that kind of sense."

/// When this silicon made its recent control actions, oldest first. Only the last AI_API_CONTROL_BUDGET_WINDOW is kept.
/mob/living/silicon/var/list/ai_api_control_times

/// Uses one control action of the rolling budget and returns null, or returns the refusal with the seconds to wait if the budget is spent.
/mob/living/silicon/proc/ai_api_spend_control_action()
	if(!ai_api_control_times)
		ai_api_control_times = list()
	var/oldest_allowed = world.time - AI_API_CONTROL_BUDGET_WINDOW
	while(length(ai_api_control_times) && ai_api_control_times[1] <= oldest_allowed)
		ai_api_control_times.Cut(1, 2)
	if(length(ai_api_control_times) >= AI_API_CONTROL_BUDGET)
		var/wait_seconds = round((ai_api_control_times[1] + AI_API_CONTROL_BUDGET_WINDOW - world.time) / (1 SECONDS), 0.1)
		return "You have made [AI_API_CONTROL_BUDGET] control actions in the last [AI_API_CONTROL_BUDGET_WINDOW / (1 SECONDS)] seconds, as many as a player could. Wait [max(wait_seconds, 0.1)] seconds, then try again."
	ai_api_control_times += world.time
	return null

/// Returns why this silicon cannot use interfaces now, or null if it can.
/mob/living/silicon/proc/ai_api_ui_problem()
	return "You cannot use that kind of interface."

/// Returns the atom the silicon sees from: its eye for an AI, its own body otherwise.
/mob/living/silicon/proc/ai_api_view_origin()
	return src

/// Returns a new scan that finds what this silicon sees. interactable scans report every machine, since any may have an interface.
/mob/living/silicon/proc/ai_api_new_scan(interactable = FALSE)
	return interactable ? new /datum/ai_api_scan/interactable : new /datum/ai_api_scan

/// Returns this silicon's own interfaces, as an assoc list of name to object.
/mob/living/silicon/proc/ai_api_own_interfaces()
	return list()

/mob/living/silicon/ai/ai_api_problem(need_eye = TRUE)
	if(stat == DEAD)
		return "You are dead."
	if(incapacitated)
		return "You are incapacitated."
	if(!need_eye)
		return null
	if(!isturf(loc))
		return "You are not in your core, so you cannot reach the camera network."
	if(aiRestorePowerRoutine)
		return "Your core has no power and you are on backup battery, so the camera network is offline."
	if(QDELETED(eyeobj))
		return "You have no camera eye right now."
	return null

/mob/living/silicon/ai/ai_api_control_problem(need_eye = TRUE)
	var/problem = ai_api_problem(need_eye)
	if(problem)
		return problem
	if(control_disabled)
		return "Your wireless control is disabled."
	return ai_api_spend_control_action()

/mob/living/silicon/ai/ai_api_ui_problem()
	if(stat == DEAD)
		return "You are dead."
	if(incapacitated)
		return "You are incapacitated."
	if(control_disabled)
		return "Your wireless control is disabled, so you cannot use remote interfaces."
	if(lacks_power())
		return "Your core has no power."
	return null

/mob/living/silicon/ai/ai_api_view_origin()
	return eyeobj

/mob/living/silicon/ai/ai_api_own_interfaces()
	if(!robot_control)
		robot_control = new /datum/robot_control(src)
	var/list/own = list()
	own[AI_API_UI_OWN_BOTS] = robot_control
	if(modularInterface)
		own[AI_API_UI_OWN_TABLET] = modularInterface
	if(GLOB.crewmonitor)
		own[AI_API_UI_OWN_CREW] = GLOB.crewmonitor
	return own
