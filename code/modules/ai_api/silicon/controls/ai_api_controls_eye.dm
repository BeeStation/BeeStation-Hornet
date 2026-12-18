/// Returns the state of the AI's sensor augmentation button, as AI_API_SENSORS_ON or AI_API_SENSORS_OFF.
/proc/ai_api_get_sensor_mode(mob/living/silicon/ai/ai)
	return ai.sensors_on ? AI_API_SENSORS_ON : AI_API_SENSORS_OFF

/// Returns the eye to the AI core, as the AI core button does.
/datum/ai_api_tool/awareness/control/view_core
	name = "view_core"
	description = "Return your camera eye to your core. Also ends any holopad projection and tracking."

/datum/ai_api_tool/awareness/control/view_core/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_problem(ai, FALSE)
	if(problem)
		return error(problem)
	ai.view_core()
	return success("Your eye is back at your core in [get_eye_area_name(ai)].")

/// Toggles the lights of the cameras near the eye, as the camera light button does.
/datum/ai_api_tool/awareness/control/toggle_camera_light
	name = "toggle_camera_light"
	description = "Switch the lights of the cameras around your eye on or off, so dark rooms are visible."

/datum/ai_api_tool/awareness/control/toggle_camera_light/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_problem(ai)
	if(problem)
		return error(problem)
	ai.toggle_camera_light()
	return success("Camera lights are now [ai.camera_light_on ? "on" : "off"].")

/// Sets the sensor augmentation button.
/datum/ai_api_tool/awareness/control/set_sensor_hud
	name = "set_sensor_hud"
	description = "Turn your sensor augmentation on or off. On, you see crew health and security status through the cameras. The button has no separate medical or security modes."
	/// The modes the tool accepts.
	var/static/list/modes = list(AI_API_SENSORS_ON, AI_API_SENSORS_OFF)

/datum/ai_api_tool/awareness/control/set_sensor_hud/build_input_schema()
	return make_schema(list("mode" = choice_property("The new state.", modes)), list("mode"))

/datum/ai_api_tool/awareness/control/set_sensor_hud/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/mode = get_choice_arg(input, "mode", modes)
	if(!mode)
		return error("\"mode\" is missing or not valid. Use one of: [english_list(modes)].")
	var/problem = get_problem(ai, FALSE)
	if(problem)
		return error(problem)
	if(ai_api_get_sensor_mode(ai) != mode)
		ai.toggle_sensors()
	if(ai_api_get_sensor_mode(ai) != mode)
		return error("The sensor augmentation did not switch [mode]. Try again in a moment.")
	return success("Sensor augmentation is [mode].")

/// Bolts or unbolts the AI core to the floor, with the Toggle Floor Bolts verb.
/datum/ai_api_tool/awareness/control/toggle_anchor
	name = "toggle_anchor"
	description = "Bolt your core to the floor or free it, as the Toggle Floor Bolts verb does. An anchored core cannot be dragged. Uses backup battery if you have no main power."

/datum/ai_api_tool/awareness/control/toggle_anchor/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	if(!isturf(ai.loc))
		return error("You are not in a core that can be bolted: you are carded or shunted. Return to a core first.")
	if(ai.stat == DEAD)
		return error("You are dead and cannot move the bolts.")
	var/was_anchored = ai.move_resist == MOVE_FORCE_VERY_STRONG
	ai.toggle_anchor()
	var/anchored = ai.move_resist == MOVE_FORCE_VERY_STRONG
	if(anchored == was_anchored)
		return error("The bolts did not move. Your core may lack the power to do it; try again once power is restored.")
	return success("You are now [anchored ? "anchored" : "unanchored"].")
