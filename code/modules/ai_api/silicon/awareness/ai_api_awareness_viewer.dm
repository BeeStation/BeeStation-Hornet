/**
 * What a silicon contributes to the shared sight, control and interface tools.
 *
 * The tools ask the viewer instead of assuming an AI, so a cyborg can reuse them with its own rules.
 * The base procs refuse, so a kind of silicon that does not override them can use nothing.
 */

/// Returns why this silicon cannot see and use the station's systems now, or null if it can. need_eye is also true for tools that look.
/mob/living/silicon/proc/ai_api_problem(need_eye = TRUE)
	return "You cannot use that kind of sense."

/// Returns why this silicon cannot click things now, or null if it can. Like a click, this also uses up the click delay.
/mob/living/silicon/proc/ai_api_control_problem(need_eye = TRUE)
	return "You cannot use that kind of sense."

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
	if(world.time <= next_click)
		return "You are acting too fast. Try again in a moment."
	next_click = world.time + AI_API_CONTROL_CLICK_DELAY
	return null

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
