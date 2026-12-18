/// Opens, bolts, electrifies and otherwise controls an airlock the eye can see, with the AI's click and airlock controls.
/datum/ai_api_tool/awareness/control/door_control
	parent_type = /datum/ai_api_tool/awareness/control/door_base
	door_type = /obj/machinery/door/airlock
	noun = "airlock"
	name = "door_control"
	description = "Control an airlock in view by name or \"x,y\". Fails if AI control is off, or it is welded, bolted, unpowered or you lack access."
	/// The actions the tool accepts.
	var/static/list/actions = list(
		AI_API_DOOR_OPEN, AI_API_DOOR_CLOSE, AI_API_DOOR_BOLT, AI_API_DOOR_UNBOLT,
		AI_API_DOOR_ELECTRIFY, AI_API_DOOR_UNELECTRIFY, AI_API_DOOR_EMERGENCY, AI_API_DOOR_LIGHTS,
	)

/datum/ai_api_tool/awareness/control/door_control/build_input_schema()
	return make_schema(list(
		"door" = text_property("Airlock name from look, or \"x,y\" on your eye's level.", AI_API_AWARE_MAX_QUERY_LENGTH),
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
		return error("\"door\" is missing, empty or too long. Give the name of an airlock in view, as shown by look, or its coordinates as \"x,y\".")
	var/problem = get_control_problem(viewer)
	if(problem)
		return error(problem)
	var/obj/machinery/door/airlock/door = find_door(viewer, query)
	if(istext(door))
		return error(door)
	problem = get_door_problem(viewer, door)
	if(problem)
		return error(problem)
	if(isAI(viewer))
		ai_api_move_eye_to(viewer, door) // Spectators follow the eye, so they see what the AI works on.
	usr = viewer
	return apply_action(viewer, door, action)

/// Returns why the AI's clicks do nothing to the door, with what would fix it, or null.
/datum/ai_api_tool/awareness/control/door_control/proc/get_door_problem(mob/living/silicon/user, obj/machinery/door/airlock/door)
	var/label = describe_door(door)
	if(door.obj_flags & EMAGGED)
		return "The [label] does not answer your commands: its controls are burned out. An engineer must replace its electronics."
	if(door.protected_door || door.is_jammed(JAMMER_PROTECTION_WIRELESS))
		return "An interference field blocks your commands to the [label]. Someone on site must open it by hand."
	if(door.aiControlDisabled == 1)
		return "The AI control wire of the [label] is cut, so you cannot command it. Ask a cyborg to repair the AI wire with [AI_API_DOOR_WIRE_TOOL], or ask an engineer."
	if(door.isAllPowerCut())
		return "The main and backup power wires of the [label] are cut, so it ignores you. Ask an engineer or a cyborg to mend its power wires with [AI_API_DOOR_WIRE_TOOL]."
	if(!door.allowed(user))
		return "You do not have access to the [label]. Ask someone with access to open it."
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
				return error("Emergency access on the [describe_door(door)] did not change. The door may be unpowered or refusing commands.")
			return success("Emergency access on the [describe_door(door)] is now [door.emergency ? "on: anyone can pass" : "off"].")
		if(AI_API_DOOR_LIGHTS)
			return toggle_lights(user, door)
	return error("Unknown action. Use one of: [english_list(actions)].")

/// Toggles the bolt lights as the airlock's light-toggle interface action does, and checks they changed.
/datum/ai_api_tool/awareness/control/door_control/proc/toggle_lights(mob/living/silicon/user, obj/machinery/door/airlock/door)
	var/was_on = door.lights
	door.lights = !door.lights
	door.update_appearance()
	if(door.lights == was_on)
		return error("The bolt lights on the [describe_door(door)] did not change.")
	return success("Bolt lights on the [describe_door(door)] are now [door.lights ? "on" : "off"].")

/// Shift-clicks the door to open or close it.
/datum/ai_api_tool/awareness/control/door_control/proc/open_or_close(mob/living/silicon/user, obj/machinery/door/airlock/door, open)
	if(open != door.density)
		return success("The [describe_door(door)] is already [open ? "open" : "closed"].")
	if(door.welded)
		return error("The [describe_door(door)] is welded shut and cannot be moved from here. Ask an engineer to cut the weld.")
	if(door.locked)
		return error("The [describe_door(door)]'s bolts are down. Use door_control with action unbolt first.")
	if(!door.hasPower())
		return error("The [describe_door(door)] has no power, so it cannot be moved from here. Restore power to its area, or ask an engineer to force it open.")
	press_shift(user, door)
	if(open == door.density)
		return error("The [describe_door(door)] did not [open ? "open" : "close"]. It may be unpowered or blocked; look again to check.")
	return success("The [describe_door(door)] is now [open ? "open" : "closed"].")

/// Control-clicks the door to toggle its bolts.
/datum/ai_api_tool/awareness/control/door_control/proc/bolt_or_unbolt(mob/living/silicon/user, obj/machinery/door/airlock/door, bolt)
	if(bolt == door.locked)
		return success("The [describe_door(door)] is already [bolt ? "bolted" : "unbolted"].")
	if(door.wires.is_cut(WIRE_BOLTS))
		return error("The [describe_door(door)]'s bolt wire is cut, so its bolts cannot be toggled. It needs repairing by someone on site.")
	if(!bolt && !door.hasPower())
		return error("The [describe_door(door)] has no power, so its bolts cannot be raised.")
	press_ctrl(user, door)
	if(bolt != door.locked)
		return error("The [describe_door(door)]'s bolts did not change.")
	return success("The [describe_door(door)] is now [bolt ? "bolted" : "unbolted"].")

/// Alt-clicks the door to toggle its electrification.
/datum/ai_api_tool/awareness/control/door_control/proc/set_electrified(mob/living/silicon/user, obj/machinery/door/airlock/door, electrify)
	if(electrify == door.isElectrified())
		return success("The [describe_door(door)] is already [electrify ? "electrified" : "not electrified"].")
	if(door.wires.is_cut(WIRE_SHOCK))
		return error("The [describe_door(door)]'s electrification wire is cut.")
	press_alt(user, door)
	if(electrify != door.isElectrified())
		return error("The [describe_door(door)]'s electrification did not change.")
	return success("The [describe_door(door)] is now [electrify ? "electrified" : "not electrified"].")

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
