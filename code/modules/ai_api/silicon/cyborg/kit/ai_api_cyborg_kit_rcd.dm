/**
 * Builds and deconstructs with the cyborg's RCD: floor, wall, airlock and deconstruct, or reports its mode and matter.
 *
 * It takes the RCD out for the cyborg, sets the mode as the RCD's radial menu or right-click would, asks the target what
 * the RCD can do to it (rcd_vals), checks matter and range as the RCD does, and then runs the RCD's own rcd_create.
 */
/datum/ai_api_tool/borg_action/rcd
	name = "cyborg_rcd"
	description = "Use your RCD: floor, wall, airlock or deconstruct adjacent, or status for mode and matter. Equips it. Takes seconds; told when done."

/datum/ai_api_tool/borg_action/rcd/build_input_schema()
	return make_schema(list(
		"action" = choice_property("floor (on space/plating), wall (on floor), airlock, deconstruct, status.", AI_API_RCD_ACTIONS),
		"target" = text_property("\"x,y\", a direction, \"here\", or a thing you see. Not needed for status.", AI_API_BORG_MAX_QUERY_LENGTH),
	), list("action"))

/datum/ai_api_tool/borg_action/rcd/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/action = get_choice_arg(input, "action", AI_API_RCD_ACTIONS)
	if(!action)
		return error("The \"action\" argument must be one of: [english_list(AI_API_RCD_ACTIONS)].")
	var/obj/item/construction/rcd/device = find_rcd(borg)
	if(!device)
		return error("You carry no RCD. Engineering models carry one; ask your AI on binary who has one.")
	if(action == AI_API_RCD_ACTION_STATUS)
		return success(describe_status(borg, device))
	var/list/resolved = resolve_rcd_target(borg, device, input, action)
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	return start_rcd_work(borg, device, action, resolved[1], resolved[2])

/// Returns the cyborg's RCD: the one in hand, else the first in its module. Null if it carries none.
/datum/ai_api_tool/borg_action/rcd/proc/find_rcd(mob/living/silicon/robot/borg)
	var/obj/item/construction/rcd/in_hand = borg.get_active_held_item()
	if(istype(in_hand))
		return in_hand
	return locate(/obj/item/construction/rcd) in borg.model?.modules

/// Returns the construction mode the action works in.
/datum/ai_api_tool/borg_action/rcd/proc/get_action_mode(action)
	switch(action)
		if(AI_API_RCD_ACTION_AIRLOCK)
			return RCD_AIRLOCK
		if(AI_API_RCD_ACTION_DECONSTRUCT)
			return RCD_DECONSTRUCT
	return RCD_FLOORWALL

/// Returns the RCD's mode, matter and reach as text.
/datum/ai_api_tool/borg_action/rcd/proc/describe_status(mob/living/silicon/robot/borg, obj/item/construction/rcd/device)
	var/datum/ai_api_cyborg_item_adapter/adapter = ai_api_cyborg_get_item_adapter(device)
	var/mode_name = adapter?.get_current_option(device, borg) || "unknown"
	var/reach = device.ranged ? "anything in view up to 7 tiles away" : "only things next to you"
	return "[strip_html_simple(device.name, AI_API_BORG_MAX_QUERY_LENGTH)]: mode [strip_html_simple(mode_name, AI_API_BORG_MAX_QUERY_LENGTH)] (floor and wall share one mode; this tool switches it for you). Matter: [describe_matter(borg, device)]. Reach: [reach]. [device == borg.module_active ? "It is your active item." : "It is in your module, not in your hand."]"

/// Returns what the RCD has left: the cell's charge for a cyborg RCD, else its matter units.
/datum/ai_api_tool/borg_action/rcd/proc/describe_matter(mob/living/silicon/robot/borg, obj/item/construction/rcd/device)
	if(istype(device, /obj/item/construction/rcd/borg))
		return borg.cell?.maxcharge ? "it runs on your cell, which holds [round(100 * borg.cell.charge / borg.cell.maxcharge)]%" : "it runs on your cell, which has no charge"
	return "[device.matter]/[device.max_matter] matter-units"

/// Returns what an action costs, in the units describe_matter() uses.
/datum/ai_api_tool/borg_action/rcd/proc/describe_cost(mob/living/silicon/robot/borg, obj/item/construction/rcd/device, cost)
	var/obj/item/construction/rcd/borg/borg_device = device
	if(istype(borg_device) && borg.cell?.maxcharge)
		return "[max(1, round(100 * cost * borg_device.energyfactor / borg.cell.maxcharge))]% of your cell"
	return "[cost] matter-units"

/// Returns list(target, label) for the action, or an error result. A tile with a thing on it gives that thing for deconstruct.
/datum/ai_api_tool/borg_action/rcd/proc/resolve_rcd_target(mob/living/silicon/robot/borg, obj/item/construction/rcd/device, list/input, action)
	var/query = get_text_arg(input, "target", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "target", AI_API_BORG_MAX_QUERY_LENGTH)] Give \"x,y\", a direction, \"here\" or the name of a thing you see.")
	var/list/resolved = resolve_tile(borg, query) || resolve_turf_target(borg, input) || resolve_visible(borg, query)
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/atom/target = resolved[1]
	if(action == AI_API_RCD_ACTION_DECONSTRUCT && isturf(target))
		var/atom/structure = find_structure(borg, device, target)
		if(structure)
			return list(structure, strip_html_simple(structure.name, AI_API_BORG_MAX_QUERY_LENGTH))
	return resolved

/// Returns list(turf, label) if the query is coordinates on the cyborg's level, else null. Any distance: range is checked later.
/datum/ai_api_tool/borg_action/rcd/proc/resolve_tile(mob/living/silicon/robot/borg, query)
	var/list/parsed = ai_api_cyborg_parse_coordinates(query)
	if(!parsed)
		return null
	var/turf/tile = locate(clamp(parsed[1], 1, world.maxx), clamp(parsed[2], 1, world.maxy), borg.z)
	return tile ? list(tile, "the [tile.name] at [ai_api_cyborg_coordinate_text(tile)]") : null

/// Returns the first thing on the tile the RCD can deconstruct, or null.
/datum/ai_api_tool/borg_action/rcd/proc/find_structure(mob/living/silicon/robot/borg, obj/item/construction/rcd/device, turf/tile)
	var/previous_mode = device.mode
	device.mode = RCD_DECONSTRUCT
	var/atom/found
	for(var/obj/thing in tile)
		if(thing.rcd_vals(borg, device))
			found = thing
			break
	device.mode = previous_mode
	return found

/// Returns whether building on the target with the floor and wall mode makes a wall rather than a floor: a finished floor or a girder.
/datum/ai_api_tool/borg_action/rcd/proc/builds_wall(atom/target)
	if(istype(target, /obj/structure/girder))
		return TRUE
	return istype(target, /turf/open/floor) && !istype(target, /turf/open/floor/plating)

/// Returns an error result if the target is the wrong kind for the action, else null.
/datum/ai_api_tool/borg_action/rcd/proc/check_target_kind(action, atom/target, label)
	if(action == AI_API_RCD_ACTION_FLOOR && builds_wall(target))
		return error("[label] already has a finished floor, so the RCD would build a wall there. Use action wall for that, or deconstruct to remove the floor. A floor goes on space, plating or a lattice.")
	if(action == AI_API_RCD_ACTION_WALL && !builds_wall(target))
		return error("A wall needs a finished floor or a girder, and [label] is neither. Build a floor first (action floor on space or a lattice), then put the wall on it.")
	return null

/// Returns the reason the RCD cannot reach the target, or null if it can.
/datum/ai_api_tool/borg_action/rcd/proc/get_reach_problem(mob/living/silicon/robot/borg, obj/item/construction/rcd/device, atom/target, label)
	if(borg.Adjacent(target))
		return null
	if(device.ranged && device.range_check(target, borg))
		return null
	return "[label] is out of reach. Your RCD only reaches things next to you; walk beside it with cyborg_move_to (it is at [ai_api_cyborg_coordinate_text(target)]) and call again."

/// Returns the hint for what the action can work on, for the error when the RCD refuses a target.
/datum/ai_api_tool/borg_action/rcd/proc/describe_valid_targets(action)
	switch(action)
		if(AI_API_RCD_ACTION_FLOOR)
			return "A floor goes on space, plating or a lattice."
		if(AI_API_RCD_ACTION_WALL)
			return "A wall goes on a finished floor or a girder."
		if(AI_API_RCD_ACTION_AIRLOCK)
			return "An airlock goes on an empty floor tile."
	return "It deconstructs walls, floors, airlocks, windows, grilles, girders and tables; reinforced walls need an upgraded RCD."

/// Checks the target, the range and the matter, then starts the RCD's own routine. Returns the result for the model.
/datum/ai_api_tool/borg_action/rcd/proc/start_rcd_work(mob/living/silicon/robot/borg, obj/item/construction/rcd/device, action, atom/target, label)
	var/datum/ai_api_tool_result/kind_problem = check_target_kind(action, target, label)
	if(kind_problem)
		return kind_problem
	var/reach_problem = get_reach_problem(borg, device, target, label)
	if(reach_problem)
		return error(reach_problem)
	var/mode = get_action_mode(action)
	var/previous_mode = device.mode
	device.mode = mode
	var/list/rcd_results = target.rcd_vals(borg, device)
	device.mode = previous_mode
	if(!rcd_results)
		return error("[label] is not a valid RCD target for \"[action]\". [describe_valid_targets(action)]")
	if(!device.checkResource(rcd_results["cost"], borg))
		return error("The RCD is out of matter for this: [action] on [label] needs [describe_cost(borg, device, rcd_results["cost"])] and it has [describe_matter(borg, device)]. Recharge, or find compressed matter.")
	if(device != borg.module_active && !ai_api_cyborg_equip_and_select(borg, device))
		return error("Could not equip the RCD: it may be broken or in use. Try cyborg_select_tool first.")
	if(mode != RCD_DECONSTRUCT)
		device.construction_mode = mode
	var/seconds = round(rcd_results["delay"] * device.delay_mod / (1 SECONDS), 0.1)
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_cyborg_run_rcd), borg, device, target, mode, "[action] on [label]")
	return success("Started: [action] on [label], about [seconds] seconds, costing [describe_cost(borg, device, rcd_results["cost"])]. Stay next to it; you are told when it is done.")

/// Runs the RCD's own construction routine in the mode, then tells the cyborg how it went.
/proc/ai_api_cyborg_run_rcd(mob/living/silicon/robot/borg, obj/item/construction/rcd/device, atom/target, mode, description)
	if(QDELETED(borg) || QDELETED(device) || QDELETED(target))
		return
	var/previous_mode = device.mode
	device.mode = mode
	var/done = device.rcd_create(target, borg)
	device.mode = previous_mode
	if(QDELETED(borg))
		return
	ai_api_cyborg_task_finished(borg, done ? "Finished: [description]." : "[capitalize(description)] did not finish: you moved, it changed, or the RCD ran out of matter.")
