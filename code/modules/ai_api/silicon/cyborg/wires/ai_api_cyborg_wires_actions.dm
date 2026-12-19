/// Lists the wires and status lights as the wire panel shows them to this cyborg. The panel must be open.
/datum/ai_api_tool/borg_action/wires/proc/list_wires(mob/living/silicon/robot/borg, obj/target, label)
	var/problem = get_panel_problem(borg, target, label)
	if(problem)
		return error(problem)
	var/list/data = target.wires.ui_data(borg)
	var/list/lines = list()
	for(var/list/wire_data as anything in data["wires"])
		if(length(lines) >= AI_API_WIRES_MAX_LISTED)
			break
		lines += describe_wire(wire_data)
	return success("Wires of [label]:\n[lines.Join("\n")]\nStatus lights:\n[describe_status(data["status"])]")

/// Returns one line about a wire from the wire panel's data: colour, state and the label if the machine shows it.
/datum/ai_api_tool/borg_action/wires/proc/describe_wire(list/wire_data)
	var/list/parts = list(wire_data["cut"] ? "CUT" : "intact")
	if(wire_data["wire"])
		parts += "labelled \"[strip_html_simple(wire_data["wire"], AI_API_BORG_MAX_QUERY_LENGTH)]\""
	if(wire_data["attached"])
		parts += "has a device attached"
	return "[wire_data["color"]]: [parts.Join(", ")]"

/// Returns the status lights as text lines, capped.
/datum/ai_api_tool/borg_action/wires/proc/describe_status(list/status)
	var/list/lines = list()
	for(var/status_line in status)
		if(length(lines) >= AI_API_WIRES_MAX_STATUS_LINES)
			break
		lines += strip_html_simple("[status_line]", AI_API_BORG_MAX_QUERY_LENGTH)
	return length(lines) ? lines.Join("\n") : "none"

/// Returns why the cyborg cannot use the machine's wire panel now, or null: panel shut, or out of reach for the panel's own checks.
/datum/ai_api_tool/borg_action/wires/proc/get_panel_problem(mob/living/silicon/robot/borg, obj/target, label)
	var/datum/wires/wire_set = target.wires
	GLOB.ai_api_ui_bridge.prepare_user(borg)
	if(!wire_set.interactable(borg))
		return "The wires of [label] are covered: its maintenance panel is closed. Use action=panel_open with the screwdriver active first. [AI_API_WIRES_USAGE]"
	if(wire_set.ui_status(borg, GLOB.physical_state) != UI_INTERACTIVE)
		return "You cannot use the wires of [label] now: you are out of reach or disabled. Stand next to it and try again."
	return null

/// Pulses, cuts or mends one wire through the wire panel's own ui_act, then reports which status lights changed.
/datum/ai_api_tool/borg_action/wires/proc/work_on_wire(mob/living/silicon/robot/borg, obj/target, label, action, list/input)
	var/problem = get_panel_problem(borg, target, label)
	if(problem)
		return error(problem)
	var/datum/wires/wire_set = target.wires
	var/color = get_text_arg(input, "wire", AI_API_WIRES_MAX_COLOR_LENGTH)
	if(!color)
		return error("[describe_text_arg_problem(input, "wire", AI_API_WIRES_MAX_COLOR_LENGTH)] Give a colour from action=list for \"[action]\". [AI_API_WIRES_USAGE]")
	color = LOWER_TEXT(color)
	if(!wire_set.get_wire(color))
		return error("\"[strip_html_simple(color, AI_API_WIRES_MAX_COLOR_LENGTH)]\" is not a wire colour of [label]. Use action=list; the colours are [english_list(assoc_to_keys(wire_set.colors))].")
	problem = get_wire_problem(borg, wire_set, color, action)
	if(problem)
		return error(problem)
	var/list/before = wire_set.get_status()
	var/ui_action = action == AI_API_WIRES_ACTION_PULSE ? AI_API_WIRES_UI_PULSE : AI_API_WIRES_UI_CUT
	if(!run_wire_ui(borg, wire_set, ui_action, color))
		return error("The wire panel of [label] did not accept that. Check you stand next to it, the panel is open and the right tool is held, then repeat. [AI_API_WIRES_USAGE]")
	return success("[capitalize(action)] the [color] wire of [label]. [describe_changes(before, wire_set.get_status())]")

/// Returns why the wire action cannot be done on this colour with these tools, or null.
/datum/ai_api_tool/borg_action/wires/proc/get_wire_problem(mob/living/silicon/robot/borg, datum/wires/wire_set, color, action)
	var/is_cut = wire_set.is_color_cut(color)
	if(action == AI_API_WIRES_ACTION_MEND && !is_cut)
		return "The [color] wire is not cut, so there is nothing to mend. Use action=list to find the CUT wires."
	if(action == AI_API_WIRES_ACTION_CUT && is_cut)
		return "The [color] wire is already cut. Use action=mend to repair it, or action=list to see the others."
	if(action == AI_API_WIRES_ACTION_PULSE && is_cut)
		return "The [color] wire is cut, so pulsing it does nothing. Mend it first with action=mend."
	var/quality = tool_for_action[action]
	if(!borg.is_holding_tool_quality(quality))
		return "You hold no [quality == TOOL_MULTITOOL ? "multitool" : "wirecutters"] to [action] a wire. [describe_tool_hint(borg, quality)]"
	return null

/// Runs the wire panel's ui_act as the cyborg, as tgui does for a click on a wire. Returns whether the panel accepted it.
/datum/ai_api_tool/borg_action/wires/proc/run_wire_ui(mob/living/silicon/robot/borg, datum/wires/wire_set, ui_action, color)
	var/datum/tgui/ui = new(borg, wire_set, AI_API_WIRES_INTERFACE)
	ui.process_status()
	if(ui.status != UI_INTERACTIVE)
		qdel(ui)
		return FALSE
	var/mob/previous_usr = usr
	usr = borg // The wire code reads usr for the user's tools and shocks.
	var/result = wire_set.ui_act(ui_action, list("wire" = color), ui, ui.state)
	usr = previous_usr
	if(!QDELETED(ui))
		qdel(ui)
	return !!result

/// Returns the status lines that changed between the two lists, or says nothing visibly changed.
/datum/ai_api_tool/borg_action/wires/proc/describe_changes(list/before, list/after)
	var/list/changed = list()
	for(var/status_line in after)
		if(!(status_line in before))
			changed += strip_html_simple("[status_line]", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!length(changed))
		return "No status light changed (some effects, like a door moving, take a moment: use action=list to check)."
	return "Now: [changed.Join(" ")]"
