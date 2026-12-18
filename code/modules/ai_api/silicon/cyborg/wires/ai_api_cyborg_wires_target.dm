/// Returns list(machine, label) for the "target" argument: coordinates "x,y" or a name of something the cyborg sees. Or an error result.
/datum/ai_api_tool/borg_action/wires/proc/resolve_wired_target(mob/living/silicon/robot/borg, list/input)
	var/query = get_text_arg(input, "target", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "target", AI_API_BORG_MAX_QUERY_LENGTH)] Give the machine's name from cyborg_look, or its coordinates \"x,y\". [AI_API_WIRES_USAGE]")
	var/turf/spot = ai_api_parse_coords(query, borg.z)
	if(spot)
		return find_wired_on_tile(borg, spot)
	var/list/resolved = resolve_visible(borg, query)
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	return check_has_wires(resolved[1], resolved[2])

/// Returns list(machine, label) of the first thing with wires on a tile the cyborg sees, or an error result.
/datum/ai_api_tool/borg_action/wires/proc/find_wired_on_tile(mob/living/silicon/robot/borg, turf/spot)
	if(!(spot in view(AI_API_BORG_VIEW_RANGE, borg)))
		return error("The tile ([spot.x],[spot.y]) is out of your sight. Walk closer with cyborg_move_to \"[spot.x],[spot.y]\", then repeat this.")
	for(var/obj/thing in spot)
		if(thing.wires)
			return check_has_wires(thing, "the [strip_html_simple(thing.name, AI_API_BORG_MAX_QUERY_LENGTH)] at ([spot.x],[spot.y])")
	return error("Nothing with wires is on ([spot.x],[spot.y]). Use cyborg_look to find the machine and its coordinates, then give its name or exact \"x,y\".")

/// Returns list(machine, label) if the thing has wires a cyborg can work on, or an error result.
/datum/ai_api_tool/borg_action/wires/proc/check_has_wires(atom/thing, label)
	var/obj/machine = thing
	if(!istype(machine) || !machine.wires)
		return error("[label] has no wires you can work on. Use cyborg_look to find an airlock, APC or other machine with a maintenance panel. [AI_API_WIRES_USAGE]")
	var/obj/machinery/door/airlock/airlock = machine
	if(istype(airlock) && airlock.security_level)
		return error("The wires of [label] are shielded by its reinforced plating, so you cannot reach them. Open it with cyborg_door_control or ask your AI.")
	return list(machine, label)
