/**
 * Doing the change: unwrenching the device with the game's own wrench path, then laying the straight pipe like the RPD does.
 */

/// Returns the item in the cyborg's module that works as a wrench, or null. A tool that can be switched to wrenching, like a hand drill, is not looked for.
/proc/ai_api_cyborg_find_wrench(mob/living/silicon/robot/borg)
	if(!borg.model)
		return null
	for(var/obj/item/item as anything in borg.model.modules)
		if(item.tool_behaviour == TOOL_WRENCH)
			return item
	return null

/// Returns the rapid pipe dispenser in the cyborg's module, or null.
/proc/ai_api_cyborg_find_rpd(mob/living/silicon/robot/borg)
	if(!borg.model)
		return null
	return locate(/obj/item/pipe_dispenser) in borg.model.modules

/**
 * Unwrenches the device with the wrench the way a player does (wrench_act: the game's own time, pressure and power rules).
 *
 * Sleeps for the tool time. Returns TRUE if the device came off.
 */
/proc/ai_api_cyborg_unwrench(mob/living/silicon/robot/borg, obj/machinery/atmospherics/components/device, obj/item/wrench)
	if(!ai_api_cyborg_equip_and_select(borg, wrench))
		return FALSE
	borg.face_atom(device)
	device.wrench_act(borg, wrench)
	return QDELETED(device)

/**
 * Lays a smart pipe on the tile in the layer and colour given, joined in the directions given, the way the RPD builds one:
 * a loose pipe fitting, wrenched down, which connects to its neighbours and joins their pipenets (item/pipe/wrench_act).
 *
 * Returns the new pipe, or null if it was not built.
 */
/proc/ai_api_cyborg_lay_pipe(mob/living/silicon/robot/borg, obj/item/pipe_dispenser/rpd, turf/tile, layer, pipe_color, join_dirs)
	var/obj/item/pipe/quaternary/fitting = new(tile, /obj/machinery/atmospherics/pipe/smart, NORTH, null, pipe_color, join_dirs)
	fitting.update()
	fitting.add_fingerprint(borg)
	fitting.set_piping_layer(layer)
	fitting.add_atom_colour(pipe_color, FIXED_COLOUR_PRIORITY)
	fitting.wrench_act(borg, rpd)
	if(!QDELETED(fitting))
		qdel(fitting)
		return null
	for(var/obj/machinery/atmospherics/pipe/smart/built in tile)
		if(built.piping_layer == layer && (built.get_init_directions() & join_dirs) == join_dirs)
			return built
	return null
