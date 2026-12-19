/// Opens or closes a firelock the eye can see, as clicking it would. Warns when it holds back fire, space or bad air.
/datum/ai_api_tool/awareness/control/firelock_control
	parent_type = /datum/ai_api_tool/awareness/control/door_base
	name = "firelock_control"
	description = "Open or close a firelock in view by name or \"x,y\". Fails if welded, unpowered or moving. Alarmed ones re-close in ~2s."
	door_type = /obj/machinery/door/firedoor
	noun = "firelock"
	/// Plain words for each firelock alarm type, as the fire alarm lights show them.
	var/static/list/hazard_names = list(
		FIRELOCK_ALARM_TYPE_HOT = "fire or superheated air",
		FIRELOCK_ALARM_TYPE_COLD = "freezing air",
		FIRELOCK_ALARM_TYPE_UNDER_PRESSURE = "space or low pressure",
		FIRELOCK_ALARM_TYPE_OVER_PRESSURE = "high pressure",
		FIRELOCK_ALARM_TYPE_GENERIC = "a fire alarm",
	)
	/// The actions the tool accepts.
	var/static/list/actions = list(AI_API_DOOR_OPEN, AI_API_DOOR_CLOSE)

/datum/ai_api_tool/awareness/control/firelock_control/build_input_schema()
	return make_schema(list(
		"firelock" = text_property("Firelock name from look, or \"x,y\" on your eye's level.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"action" = choice_property("What to do.", actions),
	), list("firelock", "action"))

/datum/ai_api_tool/awareness/control/firelock_control/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/action = get_choice_arg(input, "action", actions)
	if(!action)
		return error("\"action\" is missing or not valid. Use one of: [english_list(actions)].")
	var/query = get_text_arg(input, "firelock", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("\"firelock\" is missing, empty or too long. Give the name of a firelock in view, as shown by look, or its coordinates as \"x,y\".")
	var/problem = get_control_problem(viewer)
	if(problem)
		return error(problem)
	var/obj/machinery/door/firedoor/firelock = find_door(viewer, query)
	if(istext(firelock))
		return error(firelock)
	var/open = action == AI_API_DOOR_OPEN
	if(open != firelock.density)
		return success("The [describe_door(firelock)] is already [open ? "open" : "closed"].")
	problem = get_firelock_problem(firelock)
	if(problem)
		return error(problem)
	usr = viewer
	press_click(viewer, firelock)
	if(open == firelock.density)
		return error("The [describe_door(firelock)] did not [open ? "open" : "close"]. Look again to see what is in the way.")
	return success("The [describe_door(firelock)] is now [open ? "open" : "closed"].[open ? get_hazard_warning(firelock) : ""]")

/// Returns why the firelock ignores clicks, with what would fix it, or null.
/datum/ai_api_tool/awareness/control/firelock_control/proc/get_firelock_problem(obj/machinery/door/firedoor/firelock)
	var/label = describe_door(firelock)
	if(firelock.obj_flags & EMAGGED)
		return "The [label] does not answer your commands: its controls are burned out. A crowbar by hand or an engineer is needed."
	if(firelock.welded)
		return "The [label] is welded shut. An engineer must cut the weld with a welder."
	if(firelock.operating)
		return "The [label] is already moving. Try again in a few seconds."
	if(firelock.machine_stat & NOPOWER)
		return "The [label] has no power, so it cannot be moved from here. Restore power to its area, or have someone pry it with a crowbar."
	return null

/// Clicks the firelock as the viewer's own click does: attack_ai for an AI, which goes on to attack_silicon.
/datum/ai_api_tool/awareness/control/firelock_control/proc/press_click(mob/living/silicon/user, obj/machinery/door/firedoor/firelock)
	center_eye_on(user, firelock) // Spectators follow the eye, so they see what the AI works on.
	firelock.attack_ai(user)

/// Returns a warning, with a leading space, if the firelock is holding something back, or an empty text.
/datum/ai_api_tool/awareness/control/firelock_control/proc/get_hazard_warning(obj/machinery/door/firedoor/firelock)
	if(!firelock.alarm_type)
		return ""
	var/hazard = hazard_names[firelock.alarm_type] || "a hazard"
	var/list/tiles = list()
	for(var/turf/problem_turf as anything in firelock.issue_turfs)
		if(length(tiles) >= AI_API_DOOR_MAX_HAZARD_TILES)
			break
		tiles += ai_api_coord_text(problem_turf)
	return " WARNING: it is holding back [hazard][length(tiles) ? " at [english_list(tiles)]" : ""], so it re-closes about [AI_API_FIRELOCK_RECLOSE_SECONDS] seconds after opening. Only open it if everyone needs to pass now, as the air will flow through."

/// A cyborg's firelock tool: the same, from the cyborg's sight and its own click.
/datum/ai_api_tool/awareness/control/firelock_control/cyborg
	name = "cyborg_firelock_control"
	description = "Open or close a firelock you can see by name or \"x,y\". Fails if welded, unpowered or moving. Alarmed ones re-close in ~2s."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."

/datum/ai_api_tool/awareness/control/firelock_control/cyborg/press_click(mob/living/silicon/user, obj/machinery/door/firedoor/firelock)
	firelock.attack_robot(user)
