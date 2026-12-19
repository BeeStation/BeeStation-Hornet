/// Opens, bolts, electrifies and otherwise controls airlocks the eye can see, with the AI's click and airlock controls.
/datum/ai_api_tool/awareness/control/door_control
	parent_type = /datum/ai_api_tool/awareness/control/door_base
	door_type = /obj/machinery/door/airlock
	noun = "airlock"
	name = "door_control"
	description = "Open, close, bolt or electrify (shock) airlocks in view by name, \"x,y\" or #handle. doors: up to 12 at once. Needs AI control, power, access."
	/// The actions the tool accepts.
	var/static/list/actions = list(
		AI_API_DOOR_OPEN, AI_API_DOOR_CLOSE, AI_API_DOOR_BOLT, AI_API_DOOR_UNBOLT,
		AI_API_DOOR_ELECTRIFY, AI_API_DOOR_SHOCK_TIMED, AI_API_DOOR_UNELECTRIFY, AI_API_DOOR_EMERGENCY, AI_API_DOOR_LIGHTS,
	)

/datum/ai_api_tool/awareness/control/door_control/build_input_schema()
	return make_schema(list(
		"door" = text_property("Airlock name from look, \"x,y\" or #handle.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"doors" = list("type" = "array", "items" = list("type" = "string"), "maxItems" = AI_API_DOOR_MAX_BATCH, "description" = "Several airlocks, all given the same action. Replaces door."),
		"action" = choice_property("electrify is permanent, shock_timed lasts 30s, unelectrify ends both.", actions),
	), list("action"))

/datum/ai_api_tool/awareness/control/door_control/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/action = get_choice_arg(input, "action", actions)
	if(!action)
		return error("\"action\" is missing or not valid. Use one of: [english_list(actions)].")
	if(islist(input["doors"]))
		return control_many(viewer, input["doors"], action)
	var/query = get_text_arg(input, "door", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("\"door\" is missing, empty or too long. Give the name of an airlock in view, as shown by look, its #handle or its coordinates as \"x,y\". Or give doors, a list of up to [AI_API_DOOR_MAX_BATCH].")
	return control_one(viewer, query, action)

/// Does the action to each airlock and reports one line for each, so an area is locked down in one call.
/datum/ai_api_tool/awareness/control/door_control/proc/control_many(mob/living/silicon/viewer, list/queries, action)
	if(!length(queries))
		return error("doors is empty. List names, #handles or \"x,y\" of airlocks in view, or give a single door.")
	var/list/lines = list()
	for(var/i in 1 to min(length(queries), AI_API_DOOR_MAX_BATCH))
		var/entry = queries[i]
		if(!istext(entry) || !length(trim(entry)) || length(entry) > AI_API_AWARE_MAX_QUERY_LENGTH)
			lines += "(entry [i]): not usable. Use a name, #handle or \"x,y\"."
			continue
		var/datum/ai_api_tool_result/result = control_one(viewer, trim(entry), action)
		lines += "[echo_text(entry)]: [result.is_error ? "ERROR " : ""][replacetext(result.text, "\n", "; ")]"
	if(length(queries) > AI_API_DOOR_MAX_BATCH)
		lines += "...[length(queries) - AI_API_DOOR_MAX_BATCH] more were not done: at most [AI_API_DOOR_MAX_BATCH] per call."
	return success(lines.Join("\n"))

/// Finds the airlock the query names and does the action to it. Returns the tool result.
/datum/ai_api_tool/awareness/control/door_control/proc/control_one(mob/living/silicon/viewer, query, action)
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
		center_eye_on(viewer, door) // Spectators follow the eye, so they see what the AI works on.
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
		if(AI_API_DOOR_SHOCK_TIMED)
			return shock_timed(user, door)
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
	RETURN_TYPE(/datum/ai_api_tool_result)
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
	RETURN_TYPE(/datum/ai_api_tool_result)
	if(electrify == door.isElectrified())
		return success("The [describe_door(door)] is already [electrify ? "electrified" : "not electrified"].")
	if(door.wires.is_cut(WIRE_SHOCK))
		return error("The [describe_door(door)]'s electrification wire is cut.")
	press_alt(user, door)
	if(electrify != door.isElectrified())
		return error("The [describe_door(door)]'s electrification did not change.")
	return success("The [describe_door(door)] is now [electrify ? "electrified" : "not electrified"].")

/// Runs the airlock's own "shock-temp" interface action, which shocks it for a short time, and checks it did.
/datum/ai_api_tool/awareness/control/door_control/proc/shock_timed(mob/living/silicon/user, obj/machinery/door/airlock/door)
	if(door.wires.is_cut(WIRE_SHOCK))
		return error("The [describe_door(door)]'s electrification wire is cut.")
	var/list/outcome = GLOB.ai_api_ui_bridge.run_action(user, door, AI_API_DOOR_SHOCK_UI_ACTION, list())
	if(outcome["refused"])
		return error(outcome["refused"])
	if(!door.isElectrified())
		return error("The [describe_door(door)] was not electrified. It may be unpowered or refusing commands.")
	return success("The [describe_door(door)] is shocking anyone who touches it for [door.secondsElectrified] seconds. unelectrify ends it.")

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
