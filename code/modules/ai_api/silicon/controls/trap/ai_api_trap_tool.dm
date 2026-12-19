/**
 * Sets a trap: a room's turrets go off as bait, and when the person walks in, the game bolts the doors and arms the turrets at once.
 *
 * Destructive, so only the planner has it (see ai_api_tiers_planner_only_tool_types()). The springing runs in game code, with no model turn.
 * The panels and doors are driven through the same helpers as turret_control and door_control, so their access rules apply.
 */
/datum/ai_api_tool/awareness/control/set_trap
	name = "set_trap"
	description = "Bait a person into a room: its turrets go off now; when they enter, doors bolt and turrets arm. cancel=true ends a trap. Needs AI control."
	/// The turret modes the tool accepts.
	var/static/list/modes = list(AI_API_TRAP_MODE_STUN, AI_API_TRAP_MODE_LETHAL)
	/// The bystander rules the tool accepts.
	var/static/list/bystander_rules = list(AI_API_TRAP_BYSTANDERS_ABORT, AI_API_TRAP_BYSTANDERS_IGNORE)

/datum/ai_api_tool/awareness/control/set_trap/build_input_schema()
	return make_schema(list(
		"target" = text_property("The person: name or #handle. With cancel, only their trap ends.", AI_API_TRAP_MAX_QUERY_LENGTH),
		"area" = text_property("The trap room, by area name.", AI_API_TRAP_MAX_QUERY_LENGTH),
		"doors" = list("type" = "array", "items" = list("type" = "string"), "maxItems" = AI_API_TRAP_MAX_DOORS, "description" = "Airlock #handles to bolt. Default: the room's airlocks."),
		"mode" = choice_property("Turret mode when it springs. Default stun.", modes),
		"bystanders" = choice_property("abort holds the trap while others are inside (default); ignore springs anyway.", bystander_rules),
		"expires" = number_property("Seconds it stays armed. Default [AI_API_TRAP_DEFAULT_SECONDS].", AI_API_TRAP_MIN_SECONDS, AI_API_TRAP_MAX_SECONDS),
		"cancel" = list("type" = "boolean", "description" = "true ends your trap on target (or all). Turrets and doors are not restored."),
	), list())

/datum/ai_api_tool/awareness/control/set_trap/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_viewer(brain)
	if(!ai)
		return error(missing_body_text)
	var/cancelling = get_bool_arg(input, "cancel", FALSE)
	if(isnull(cancelling))
		return error(describe_bool_arg_problem(input, "cancel"))
	if(cancelling)
		return cancel_traps(brain, ai, input)
	return set_new_trap(brain, ai, input)

/// Ends the brain's traps, or only those on one person, and says what stays as it is.
/datum/ai_api_tool/awareness/control/set_trap/proc/cancel_traps(datum/ai_api_brain/silicon/brain, mob/living/silicon/ai/ai, list/input)
	var/list/ending = list()
	for(var/datum/ai_api_trap/trap as anything in brain.get_traps())
		if(trap.state != AI_API_TRAP_SPRUNG)
			ending += trap
	var/query = get_text_arg(input, "target", AI_API_TRAP_MAX_QUERY_LENGTH)
	if(!isnull(input["target"]) && !query)
		return error(describe_text_arg_problem(input, "target", AI_API_TRAP_MAX_QUERY_LENGTH))
	if(query)
		var/mob/living/person = find_target(brain, ai, query)
		if(istext(person))
			return error(person)
		for(var/datum/ai_api_trap/trap as anything in ending.Copy())
			if(trap.target != person)
				ending -= trap
	if(!length(ending))
		return error("You have no armed trap[query ? " on [echo_text(query)]" : ""] to cancel.")
	var/list/names = list()
	for(var/datum/ai_api_trap/trap as anything in ending)
		names += "[trap.target_name] in [trap.area_name]"
		qdel(trap)
	return success("Cancelled the trap[length(ending) == 1 ? "" : "s"]: [english_list(names)]. Their turrets and doors stay as they are: restore them with turret_control and door_control if you want.")

/// Checks the input, switches the room's turrets off as bait and arms the trap. Returns the plan or the reason it cannot be set.
/datum/ai_api_tool/awareness/control/set_trap/proc/set_new_trap(datum/ai_api_brain/silicon/brain, mob/living/silicon/ai/ai, list/input)
	var/target_query = get_text_arg(input, "target", AI_API_TRAP_MAX_QUERY_LENGTH)
	if(!target_query)
		return error("[describe_text_arg_problem(input, "target", AI_API_TRAP_MAX_QUERY_LENGTH)] Give the name or #handle of the person to trap.")
	var/area_query = get_text_arg(input, "area", AI_API_TRAP_MAX_QUERY_LENGTH)
	if(!area_query)
		return error("[describe_text_arg_problem(input, "area", AI_API_TRAP_MAX_QUERY_LENGTH)] Give the area name of the trap room.")
	var/list/settings = read_settings(input)
	if(istext(settings))
		return error(settings)
	if(length(brain.get_traps()) >= AI_API_TRAP_MAX_ACTIVE)
		return error("You already have [AI_API_TRAP_MAX_ACTIVE] traps armed. End one with set_trap cancel=true first.")
	var/problem = ai.ai_api_control_problem(FALSE)
	if(problem)
		return error(problem)
	var/mob/living/target = find_target(brain, ai, target_query)
	if(istext(target))
		return error(target)
	var/list/rooms = find_rooms(brain, area_query)
	if(istext(rooms))
		return error(rooms)
	var/area/first_room = rooms[1]
	var/area_name = brain.escape_untrusted_text(ai_api_display_name(first_room.name), AI_API_TRAP_MAX_NAME_LENGTH)
	problem = get_target_problem(brain, target, rooms, area_name)
	if(problem)
		return error(problem)
	return build_trap(brain, ai, input, target, rooms, area_name, settings)

/// Returns the trap's mode, bystander rule and seconds as an assoc list, or error text.
/datum/ai_api_tool/awareness/control/set_trap/proc/read_settings(list/input)
	var/mode = get_choice_arg(input, "mode", modes)
	if(!isnull(input["mode"]) && !mode)
		return "\"mode\" is not valid. Use one of: [english_list(modes)], or leave it out for stun."
	var/rule = get_choice_arg(input, "bystanders", bystander_rules)
	if(!isnull(input["bystanders"]) && !rule)
		return "\"bystanders\" is not valid. Use one of: [english_list(bystander_rules)], or leave it out for abort."
	var/seconds = AI_API_TRAP_DEFAULT_SECONDS
	if(!isnull(input["expires"]))
		seconds = get_number_arg(input, "expires", AI_API_TRAP_MIN_SECONDS, AI_API_TRAP_MAX_SECONDS)
		if(isnull(seconds))
			return describe_number_arg_problem(input, "expires", AI_API_TRAP_MIN_SECONDS, AI_API_TRAP_MAX_SECONDS)
	return list("mode" = mode || AI_API_TRAP_MODE_STUN, "rule" = rule || AI_API_TRAP_BYSTANDERS_ABORT, "seconds" = round(seconds))

/// Returns why this person cannot be trapped in these rooms, or null: dead, already inside, or already trapped.
/datum/ai_api_tool/awareness/control/set_trap/proc/get_target_problem(datum/ai_api_brain/silicon/brain, mob/living/target, list/rooms, area_name)
	var/name = brain.escape_untrusted_text(target.name, AI_API_TRAP_MAX_NAME_LENGTH)
	if(target.stat == DEAD)
		return "[name] is dead, so nobody can be lured."
	if(get_area(target) in rooms)
		return "[name] is already in [area_name]: a trap springs when they walk in. Wait until they leave, or use turret_control and door_control now."
	for(var/datum/ai_api_trap/trap as anything in brain.get_traps())
		if(trap.target == target)
			return "You already have a trap on [name]. End it with set_trap cancel=true and target first."
	return null

/// Switches the turrets off, arms the trap and returns the plan.
/datum/ai_api_tool/awareness/control/set_trap/proc/build_trap(datum/ai_api_brain/silicon/brain, mob/living/silicon/ai/ai, list/input, mob/living/target, list/rooms, area_name, list/settings)
	var/list/unusable = list()
	var/list/panels = find_panels(ai, rooms, area_name, unusable)
	if(istext(panels))
		return error(panels)
	var/list/skipped = list()
	var/list/doors = find_doors(ai, input, rooms, area_name, skipped)
	if(istext(doors))
		return error(doors)
	var/datum/ai_api_tool/awareness/control/turret_control/helper = ai_api_trap_turret_helper()
	for(var/obj/machinery/turretid/panel as anything in panels)
		var/problem = helper.apply_action(ai, panel, AI_API_TURRET_OFF)
		if(problem)
			return error("The bait did not work, so no trap is set. [problem]")
	var/lethal = settings["mode"] == AI_API_TRAP_MODE_LETHAL
	var/abort_on_bystanders = settings["rule"] == AI_API_TRAP_BYSTANDERS_ABORT
	new /datum/ai_api_trap(brain, target, rooms, panels, doors, lethal, abort_on_bystanders, settings["seconds"])
	return success(describe_plan(brain, target, rooms, area_name, panels, doors, settings, length(skipped) + length(unusable)))

/// Returns the plan the model reads when a trap is set: the turrets, the doors and how long it stays armed.
/datum/ai_api_tool/awareness/control/set_trap/proc/describe_plan(datum/ai_api_brain/silicon/brain, mob/living/target, list/rooms, area_name, list/panels, list/doors, list/settings, left_out)
	var/in_room = 0
	var/elsewhere = 0
	for(var/obj/machinery/turretid/panel as anything in panels)
		for(var/obj/machinery/porta_turret/turret as anything in panel.turrets)
			if(get_area(turret) in rooms)
				in_room++
			else
				elsewhere++
	var/name = brain.escape_untrusted_text(target.name, AI_API_TRAP_MAX_NAME_LENGTH)
	var/rule = settings["rule"] == AI_API_TRAP_BYSTANDERS_ABORT ? "it holds while anyone else is inside" : "it springs even with others inside"
	return "Trap set for [name] in [area_name]. Bait: [in_room] turret[in_room == 1 ? "" : "s"] switched off[elsewhere ? " (their panel also covers [elsewhere] elsewhere)" : ""]. \
		When they step in, [length(doors)] door[length(doors) == 1 ? "" : "s"] bolt and the turrets go [settings["mode"]] at once, with no turn of yours; [rule]. \
		Armed [settings["seconds"]]s. You are told when it springs.[left_out ? " [left_out] door or panel could not be used and was left out." : ""] \
		set_trap cancel=true ends it; that restores nothing."
