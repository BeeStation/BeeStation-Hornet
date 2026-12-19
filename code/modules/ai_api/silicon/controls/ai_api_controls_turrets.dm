/**
 * Switches a turret control panel on or off and between stun and lethal, and lists the turrets it covers.
 *
 * Every change is the panel's own ui_act, run through the interface bridge, so the panel's access check and the game's
 * rules for who may use it apply. The panel's AI firewall (ailock) is checked here, as the AI's and cyborg's clicks do,
 * because ui_act does not. Used by both the AI and a cyborg.
 */
/datum/ai_api_tool/awareness/control/turret_control
	name = "turret_control"
	description = "Read a turret control panel in view (name or #handle); turn on/off or set lethal/stun. Lists its turrets."
	viewer_type = /mob/living/silicon
	missing_body_text = "You have no silicon body."
	/// The actions the tool accepts. Leaving the action out only reads the panel.
	var/static/list/actions = list(AI_API_TURRET_ON, AI_API_TURRET_OFF, AI_API_TURRET_LETHAL, AI_API_TURRET_STUN)

/datum/ai_api_tool/awareness/control/turret_control/build_input_schema()
	return make_schema(list(
		"panel" = text_property("Turret control panel name from look, \"x,y\" or #handle.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"action" = choice_property("Omit to just read the panel. lethal makes its turrets shoot to kill.", actions),
	), list("panel"))

/datum/ai_api_tool/awareness/control/turret_control/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/query = get_text_arg(input, "panel", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("\"panel\" is missing, empty or too long. Give the name of a turret control panel in view (look or search_view), its #handle or its coordinates as \"x,y\".")
	var/action = get_choice_arg(input, "action", actions)
	if(!isnull(input["action"]) && !action)
		return error("\"action\" is not valid. Use one of: [english_list(actions)], or leave it out to just read the panel.")
	var/problem = action ? get_control_problem(viewer) : get_problem(viewer)
	if(problem)
		return error(problem)
	var/obj/machinery/turretid/panel = find_visible(viewer, /obj/machinery/turretid, query, "turret control panel")
	if(istext(panel))
		return error(panel)
	if(!action)
		return success(describe_panel(viewer, panel))
	problem = get_panel_problem(viewer, panel)
	if(problem)
		return error(problem)
	problem = apply_action(viewer, panel, action)
	if(problem)
		return error(problem)
	return success(describe_panel(viewer, panel))

/// Returns why the panel does not answer the silicon, with what would fix it, or null.
/datum/ai_api_tool/awareness/control/turret_control/proc/get_panel_problem(mob/living/silicon/user, obj/machinery/turretid/panel)
	if(panel.machine_stat & (BROKEN | NOPOWER))
		return "The [panel.name] is broken or unpowered, so it cannot be changed. Restore power to its area or have it repaired."
	if(panel.ailock)
		return "The [panel.name] has a firewall that keeps silicons out. Someone on site must change it by hand."
	if(!panel.allowed(user))
		return "You do not have access to the [panel.name]. Ask someone with access, or use a panel your access covers."
	return null

/// Makes the panel match the action through its own interface actions. Returns an error text, or null if it ended as asked.
/datum/ai_api_tool/awareness/control/turret_control/proc/apply_action(mob/living/silicon/user, obj/machinery/turretid/panel, action)
	var/wants_power = action == AI_API_TURRET_ON || action == AI_API_TURRET_OFF
	var/wanted = (action == AI_API_TURRET_ON || action == AI_API_TURRET_LETHAL)
	var/ui_action = wants_power ? AI_API_TURRET_UI_POWER : AI_API_TURRET_UI_MODE
	var/current = wants_power ? panel.enabled : panel.lethal
	if(!!current == wanted)
		return null
	log_game("[key_name(user)] (AI API) set the turrets of [panel.name] to [action].")
	var/list/outcome = GLOB.ai_api_ui_bridge.run_action(user, panel, ui_action, list())
	if(outcome["refused"])
		return outcome["refused"]
	if(!!(wants_power ? panel.enabled : panel.lethal) != wanted)
		return "The [panel.name] did not change. It may refuse your commands; look again to check."
	return null

/// Returns the panel's state and the turrets it covers, as text.
/datum/ai_api_tool/awareness/control/turret_control/proc/describe_panel(mob/living/silicon/viewer, obj/machinery/turretid/panel)
	var/datum/ai_api_handle_table/handles = ai_api_handle_table_of(viewer)
	var/list/lines = list("[panel.name] [ai_api_handle_tag(handles, panel)] [ai_api_coord_text(panel)]: turrets [panel.enabled ? "ON" : "OFF"], mode [panel.lethal ? "LETHAL" : "stun"].[panel.ailock ? " It has an AI firewall." : ""]")
	var/list/covered = list()
	for(var/obj/machinery/porta_turret/turret in panel.turrets)
		if(length(covered) >= AI_API_TURRET_MAX_LISTED)
			break
		covered += "[turret.name] [ai_api_coord_text(turret)][describe_turret_condition(turret)]"
	var/more = length(panel.turrets) - length(covered)
	lines += length(covered) ? "Covers [length(panel.turrets)] turret[length(panel.turrets) == 1 ? "" : "s"]: [english_list(covered)][more > 0 ? " and [more] more" : ""]." : "It covers no turrets."
	return lines.Join("\n")

/// Returns " (broken)" or " (unpowered)" for a turret that cannot fire, or an empty text.
/datum/ai_api_tool/awareness/control/turret_control/proc/describe_turret_condition(obj/machinery/porta_turret/turret)
	if(turret.machine_stat & BROKEN)
		return " (broken)"
	if(turret.machine_stat & NOPOWER)
		return " (unpowered)"
	return ""
