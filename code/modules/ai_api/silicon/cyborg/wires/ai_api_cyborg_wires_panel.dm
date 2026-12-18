/// Opens or closes the maintenance panel by clicking the machine with the active screwdriver, as a player cyborg does.
/datum/ai_api_tool/borg_action/wires/proc/set_panel(mob/living/silicon/robot/borg, obj/target, label, open)
	var/obj/machinery/machine = target
	if(!istype(machine))
		return error("[label] has no maintenance panel. Work on a machine such as an airlock, found with cyborg_look. [AI_API_WIRES_USAGE]")
	if(machine.panel_open == open)
		return success("The panel of [label] is already [open ? "open" : "closed"].[open ? " Use action=list to see the wires." : ""]")
	var/obj/item/active_item = borg.get_active_held_item()
	if(active_item?.tool_behaviour != TOOL_SCREWDRIVER)
		return error("You need a screwdriver as your active item to [open ? "open" : "close"] the panel. [describe_tool_hint(borg, TOOL_SCREWDRIVER)]")
	borg.ClickOn(machine)
	if(QDELETED(machine) || machine.panel_open != open)
		return error("The panel of [label] did not [open ? "open" : "close"]: your click did not register (you were still busy) or the machine refused. Wait a moment and repeat it. If it keeps failing, the machine may not have a panel you can open.")
	return success("You [open ? "open" : "close"] the panel of [label].[open ? " Use action=list to see its wires. Select the multitool or wirecutters with cyborg_select_tool before pulsing, cutting or mending." : " Its wires are covered again."]")

/// Returns text telling how to get the tool: the module's item by name with cyborg_select_tool, or that the model has none.
/datum/ai_api_tool/borg_action/wires/proc/describe_tool_hint(mob/living/silicon/robot/borg, quality)
	for(var/obj/item/candidate in borg.model?.modules)
		if(candidate.tool_behaviour == quality)
			return "Select \"[strip_html_simple(candidate.name, AI_API_BORG_MAX_QUERY_LENGTH)]\" with cyborg_select_tool."
	return "Your model carries none. Ask your AI on AI Private to send an Engineering cyborg, which has all three wire tools."
