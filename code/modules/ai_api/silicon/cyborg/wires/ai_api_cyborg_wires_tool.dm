/**
 * Lets a cyborg work on the wires of a machine, as a player cyborg does with a screwdriver, multitool and wirecutters.
 *
 * The panel is opened and closed by clicking the machine with the screwdriver (the machine's own screwdriver_act).
 * Wires are pulsed, cut and mended through the wire panel's own ui_act, run with the cyborg as the user, so the wire
 * datum's own checks apply (panel open, tool in hand, reach). The cyborg sees only what the wire panel shows a player:
 * colours, cut state, labels the machine shows and the status lights. Colours are randomised each round.
 */
/datum/ai_api_tool/borg_action/wires
	name = "cyborg_wires"
	description = "Work on the wires of a machine next to you, such as an airlock: open or close its maintenance panel (screwdriver), list its wires (colour, cut or intact, label if shown) and status lights, pulse a wire (multitool), cut or mend a wire (wirecutters). Select the tool with cyborg_select_tool first. Mending is safe; pulsing unknown wires can shock you or bolt the door. Reports the status lights that changed."
	/// The tool each wire action needs, by the tool quality the wire panel checks.
	var/static/list/tool_for_action = list(
		AI_API_WIRES_ACTION_PULSE = TOOL_MULTITOOL,
		AI_API_WIRES_ACTION_CUT = TOOL_WIRECUTTER,
		AI_API_WIRES_ACTION_MEND = TOOL_WIRECUTTER,
	)

/datum/ai_api_tool/borg_action/wires/build_input_schema()
	return make_schema(list(
		"target" = text_property("Name of a machine you can see, as cyborg_look shows it, or its coordinates \"x,y\". You must be next to it.", AI_API_BORG_MAX_QUERY_LENGTH),
		"action" = choice_property("panel_open and panel_close need the screwdriver active; list needs the panel open; pulse needs the multitool; cut and mend need the wirecutters.", AI_API_WIRES_ACTIONS),
		"wire" = text_property("Wire colour as list shows it, such as \"red\". Only for pulse, cut and mend.", AI_API_WIRES_MAX_COLOR_LENGTH),
	), list("target", "action"))

/datum/ai_api_tool/borg_action/wires/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/action = get_choice_arg(input, "action", AI_API_WIRES_ACTIONS)
	if(!action)
		return error("\"action\" must be one of [english_list(AI_API_WIRES_ACTIONS)]. [AI_API_WIRES_USAGE]")
	var/list/resolved = resolve_wired_target(borg, input)
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/obj/target = resolved[1]
	var/label = resolved[2]
	if(!borg.Adjacent(target))
		return error("You are not next to [label]. Walk next to it first with cyborg_move_to \"[get_target_coords(target)]\", then repeat this. [AI_API_WIRES_USAGE]")
	switch(action)
		if(AI_API_WIRES_ACTION_PANEL_OPEN, AI_API_WIRES_ACTION_PANEL_CLOSE)
			return set_panel(borg, target, label, action == AI_API_WIRES_ACTION_PANEL_OPEN)
		if(AI_API_WIRES_ACTION_LIST)
			return list_wires(borg, target, label)
	return work_on_wire(borg, target, label, action, input)

/// Returns "x,y" of the tile the thing is on, for telling the cyborg where to walk.
/datum/ai_api_tool/borg_action/wires/proc/get_target_coords(atom/target)
	var/turf/place = get_turf(target)
	return place ? "[place.x],[place.y]" : "?"
