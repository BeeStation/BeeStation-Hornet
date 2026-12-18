/// Direction words that name the tile next to the cyborg, for walls and floors, which have no name to look up.
#define AI_API_DECONSTRUCT_DIRECTIONS list("north" = NORTH, "south" = SOUTH, "east" = EAST, "west" = WEST, "northeast" = NORTHEAST, "northwest" = NORTHWEST, "southeast" = SOUTHEAST, "southwest" = SOUTHWEST)

/**
 * Deconstructs something with the RCD in hand: the action a player does by right-clicking with it.
 *
 * The tool sets the RCD to deconstruct as the right-click does, checks what the RCD itself checks (rcd_vals, ammo)
 * and runs the RCD's own rcd_create, which takes a few seconds. The cyborg is told when it is done.
 */
/datum/ai_api_tool/borg_action/deconstruct
	name = "cyborg_deconstruct"
	description = "Deconstruct something next to you with the RCD in your active hand, like right-clicking with it: a wall, floor, airlock, window, grille or girder. Target: the name of a thing you can see, or a direction (north, south, east, west, northeast...) for the wall or floor beside you. It takes a few seconds and costs RCD charge; you are told when it is done."

/datum/ai_api_tool/borg_action/deconstruct/build_input_schema()
	return make_schema(list("target" = text_property("Name of something you can see, or a direction (north, south, east, west, northeast, northwest, southeast, southwest) for the tile beside you.", AI_API_BORG_MAX_QUERY_LENGTH)), list("target"))

/datum/ai_api_tool/borg_action/deconstruct/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/obj/item/construction/rcd/device = borg.get_active_held_item()
	if(!istype(device))
		return error("You need an RCD as your active item to deconstruct. Equip one with cyborg_select_tool (Engineering models carry one).")
	var/list/resolved = resolve_target(borg, input)
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/atom/target = resolved[1]
	var/label = resolved[2]
	if(!borg.Adjacent(target))
		return error("[label] is too far away. Walk next to it with cyborg_move_to first.")
	// The right-click sets this before it asks the target what the RCD can do to it.
	device.mode = RCD_DECONSTRUCT
	var/list/rcd_results = target.rcd_vals(borg, device)
	device.mode = device.construction_mode
	if(!rcd_results)
		return error("The RCD cannot deconstruct [label]. It works on walls, floors, airlocks, windows, grilles and girders; reinforced walls need an upgraded RCD.")
	if(!device.checkResource(rcd_results["cost"], borg))
		return error("The RCD does not have enough charge to deconstruct [label]. Reload it with matter or recharge.")
	var/seconds = round(rcd_results["delay"] * device.delay_mod / (1 SECONDS), 0.1)
	INVOKE_ASYNC(src, PROC_REF(run_deconstruct), borg, device, target, label)
	return success("Deconstructing [label], about [seconds] seconds. Stay next to it; you are told when it is done.")

/// Returns list(target, label) for the target argument: a direction names the adjacent tile, anything else a visible thing. Or an error result.
/datum/ai_api_tool/borg_action/deconstruct/proc/resolve_target(mob/living/silicon/robot/borg, list/input)
	var/query = get_text_arg(input, "target", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "target", AI_API_BORG_MAX_QUERY_LENGTH)] Give the name of something you can see, or a direction such as north.")
	var/list/directions = AI_API_DECONSTRUCT_DIRECTIONS
	var/direction = directions[lowertext(query)]
	if(direction)
		var/turf/beside = get_step(borg, direction)
		if(!beside)
			return error("There is no tile to the [lowertext(query)] of you.")
		return list(beside, "the [beside.name] to the [lowertext(query)]")
	return resolve_visible(borg, query)

/// Runs the RCD's own construction routine in deconstruct mode, then tells the cyborg how it went.
/datum/ai_api_tool/borg_action/deconstruct/proc/run_deconstruct(mob/living/silicon/robot/borg, obj/item/construction/rcd/device, atom/target, label)
	device.mode = RCD_DECONSTRUCT
	var/done = device.rcd_create(target, borg)
	device.mode = device.construction_mode
	if(QDELETED(borg))
		return
	ai_api_cyborg_task_finished(borg, done ? "Finished deconstructing [label]." : "Deconstructing [label] did not finish: you moved, it changed, or the RCD ran out of charge.")

#undef AI_API_DECONSTRUCT_DIRECTIONS
