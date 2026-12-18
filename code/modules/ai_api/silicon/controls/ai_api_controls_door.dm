/// Opens, bolts, electrifies and otherwise controls an airlock the eye can see, with the AI's click and airlock controls.
/datum/ai_api_tool/awareness/control/door_control
	name = "door_control"
	description = "Control an airlock your eye can see, as clicking it would: open, close, bolt, unbolt, electrify, unelectrify, toggle emergency access or toggle the bolt lights. Fails if AI control is disabled on the door, it is welded, bolted or unpowered, or you lack access."
	/// The actions the tool accepts.
	var/static/list/actions = list(
		AI_API_DOOR_OPEN, AI_API_DOOR_CLOSE, AI_API_DOOR_BOLT, AI_API_DOOR_UNBOLT,
		AI_API_DOOR_ELECTRIFY, AI_API_DOOR_UNELECTRIFY, AI_API_DOOR_EMERGENCY, AI_API_DOOR_LIGHTS,
	)

/datum/ai_api_tool/awareness/control/door_control/build_input_schema()
	return make_schema(list(
		"door" = text_property("Name of the airlock, as shown by look. Closed doors are matched by name too.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"action" = choice_property("What to do.", actions),
	), list("door", "action"))

/datum/ai_api_tool/awareness/control/door_control/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/action = get_choice_arg(input, "action", actions)
	if(!action)
		return error("\"action\" is missing or not valid. Use one of: [english_list(actions)].")
	var/query = get_text_arg(input, "door", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("\"door\" is missing, empty or too long. Give the name of an airlock in view, as shown by look.")
	var/problem = get_control_problem(viewer)
	if(problem)
		return error(problem)
	var/obj/machinery/door/airlock/door = find_visible(viewer, /obj/machinery/door/airlock, query, "airlock")
	if(istext(door))
		return error(door)
	problem = get_door_problem(viewer, door)
	if(problem)
		return error(problem)
	usr = viewer
	return apply_action(viewer, door, action)

/// Returns why the AI's clicks do nothing to the door, or null.
/datum/ai_api_tool/awareness/control/door_control/proc/get_door_problem(mob/living/silicon/user, obj/machinery/door/airlock/door)
	if(door.obj_flags & EMAGGED)
		return "The [door.name] does not answer your commands."
	if(!door.canAIControl(user))
		return "AI control is disabled on the [door.name]: its wires, power or an interference field cut you off.[door.aiControlDisabled == 1 ? " It would have to be hacked back." : ""]"
	if(!door.allowed(user))
		return "You do not have access to the [door.name]."
	return null

/// Does the action as the matching click and returns the tool result. Checks the door really changed.
/datum/ai_api_tool/awareness/control/door_control/proc/apply_action(mob/living/silicon/user, obj/machinery/door/airlock/door, action)
	switch(action)
		if(AI_API_DOOR_OPEN, AI_API_DOOR_CLOSE)
			return open_or_close(user, door, action == AI_API_DOOR_OPEN)
		if(AI_API_DOOR_BOLT, AI_API_DOOR_UNBOLT)
			return bolt_or_unbolt(user, door, action == AI_API_DOOR_BOLT)
		if(AI_API_DOOR_ELECTRIFY, AI_API_DOOR_UNELECTRIFY)
			return set_electrified(user, door, action == AI_API_DOOR_ELECTRIFY)
		if(AI_API_DOOR_EMERGENCY)
			var/was_emergency = door.emergency
			press_ctrl_shift(user, door)
			if(door.emergency == was_emergency)
				return error("Emergency access on the [door.name] did not change. The door may be unpowered or refusing commands.")
			return success("Emergency access on the [door.name] is now [door.emergency ? "on: anyone can pass" : "off"].")
		if(AI_API_DOOR_LIGHTS)
			return toggle_lights(user, door)
	return error("Unknown action. Use one of: [english_list(actions)].")

/// Toggles the bolt lights as the airlock's light-toggle interface action does, and checks they changed.
/datum/ai_api_tool/awareness/control/door_control/proc/toggle_lights(mob/living/silicon/user, obj/machinery/door/airlock/door)
	var/was_on = door.lights
	door.lights = !door.lights
	door.update_appearance()
	if(door.lights == was_on)
		return error("The bolt lights on the [door.name] did not change.")
	return success("Bolt lights on the [door.name] are now [door.lights ? "on" : "off"].")

/// Shift-clicks the door to open or close it.
/datum/ai_api_tool/awareness/control/door_control/proc/open_or_close(mob/living/silicon/user, obj/machinery/door/airlock/door, open)
	if(open != door.density)
		return success("The [door.name] is already [open ? "open" : "closed"].")
	if(door.welded)
		return error("The [door.name] is welded shut and cannot be moved from here. Ask an engineer to cut the weld.")
	if(door.locked)
		return error("The [door.name]'s bolts are down. Use door_control with action unbolt first.")
	press_shift(user, door)
	if(open == door.density)
		return error("The [door.name] did not [open ? "open" : "close"]. It may be unpowered or blocked; look again to check.")
	return success("The [door.name] is now [open ? "open" : "closed"].")

/// Control-clicks the door to toggle its bolts.
/datum/ai_api_tool/awareness/control/door_control/proc/bolt_or_unbolt(mob/living/silicon/user, obj/machinery/door/airlock/door, bolt)
	if(bolt == door.locked)
		return success("The [door.name] is already [bolt ? "bolted" : "unbolted"].")
	if(door.wires.is_cut(WIRE_BOLTS))
		return error("The [door.name]'s bolt wire is cut, so its bolts cannot be toggled. It needs repairing by someone on site.")
	if(!bolt && !door.hasPower())
		return error("The [door.name] has no power, so its bolts cannot be raised.")
	press_ctrl(user, door)
	if(bolt != door.locked)
		return error("The [door.name]'s bolts did not change.")
	return success("The [door.name] is now [bolt ? "bolted" : "unbolted"].")

/// Alt-clicks the door to toggle its electrification.
/datum/ai_api_tool/awareness/control/door_control/proc/set_electrified(mob/living/silicon/user, obj/machinery/door/airlock/door, electrify)
	if(electrify == door.isElectrified())
		return success("The [door.name] is already [electrify ? "electrified" : "not electrified"].")
	if(door.wires.is_cut(WIRE_SHOCK))
		return error("The [door.name]'s electrification wire is cut.")
	press_alt(user, door)
	if(electrify != door.isElectrified())
		return error("The [door.name]'s electrification did not change.")
	return success("The [door.name] is now [electrify ? "electrified" : "not electrified"].")

/// Shift-clicks the door as the user's own click handler would. A cyborg's tool overrides these four with the cyborg's click procs.
/datum/ai_api_tool/awareness/control/door_control/proc/press_shift(mob/living/silicon/user, obj/machinery/door/airlock/door)
	door.AIShiftClick(user)

/// Control-clicks the door.
/datum/ai_api_tool/awareness/control/door_control/proc/press_ctrl(mob/living/silicon/user, obj/machinery/door/airlock/door)
	door.AICtrlClick(user)

/// Alt-clicks the door.
/datum/ai_api_tool/awareness/control/door_control/proc/press_alt(mob/living/silicon/user, obj/machinery/door/airlock/door)
	door.ai_click_alt(user)

/// Control-shift-clicks the door.
/datum/ai_api_tool/awareness/control/door_control/proc/press_ctrl_shift(mob/living/silicon/user, obj/machinery/door/airlock/door)
	door.AICtrlShiftClick(user)
