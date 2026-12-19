/**
 * Shared code of the engineering tools: eyes for pipes, gases and the supermatter.
 *
 * Read-only. A tool only reads what the viewer could see through its cameras (an AI) or its own eyes (a cyborg),
 * found with the same scan and names as look and examine. The cyborg's tools override the viewer hooks.
 * Not offered to the model itself, only its subtypes are.
 */
/datum/ai_api_tool/awareness/engineering
	/// Whether a name that is also an area's name gives the area's reading rather than one of the several devices called that. The air scan sets it.
	var/prefer_area_reading = FALSE

/// Returns the things the viewer sees by name, as an assoc list of label to thing. Nearest first.
/datum/ai_api_tool/awareness/engineering/proc/get_named_view(mob/living/silicon/viewer)
	var/datum/ai_api_scan/scan = viewer.ai_api_new_scan()
	return scan.label(scan.collect_all(viewer, AI_API_AWARE_SEARCH_MAX_RANGE))

/// Returns TRUE if the thing is something this tool can take as a target. Subtypes override.
/datum/ai_api_tool/awareness/engineering/proc/is_target(atom/thing)
	return FALSE

/// Returns what the model should do when it names nothing usable. Subtypes say what kind of thing they take.
/datum/ai_api_tool/awareness/engineering/proc/get_target_hint()
	return "Call look or search_view for the name of a device you can see, or give \"x,y\"."

/**
 * Finds the target the query names: "x,y" of a tile a camera covers, a name in the eye's view, or a name anywhere a camera covers.
 *
 * Returns the thing, or text for an error the model can act on: nothing matched, several did, or no camera covers the place.
 */
/datum/ai_api_tool/awareness/engineering/proc/resolve_target(mob/living/silicon/viewer, query)
	var/static/regex/coordinate_regex = regex(@"^\s*(\d+)\s*,\s*(\d+)\s*$")
	var/handled = lookup_handle(viewer, query)
	if(!isnull(handled))
		return resolve_handled(viewer, handled)
	if(coordinate_regex.Find(query))
		return resolve_at(viewer, text2num(coordinate_regex.group[1]), text2num(coordinate_regex.group[2]))
	var/list/labelled = get_named_view(viewer)
	var/list/candidates = list()
	for(var/label in labelled)
		if(is_target(labelled[label]))
			candidates[label] = labelled[label]
	var/list/matches = find_matches(assoc_to_keys(candidates), query)
	if(length(matches) > 1)
		return resolve_several(viewer, candidates, matches, query)
	if(length(matches))
		return candidates[matches[1]]
	return resolve_in_cameras(viewer, query)

/// Returns the nearest of several devices when the query is the name of an area they stand in, noting which, or text for an error that says how to pick one.
/datum/ai_api_tool/awareness/engineering/proc/resolve_several(mob/living/silicon/viewer, list/candidates, list/matches, query)
	if(!prefer_area_reading && length(ai_api_close_area_names(query)) == 1)
		pending_note = "\"[query]\" is an area with [length(matches)] devices: using the nearest, [matches[1]]. Name another to trace a different network."
		return candidates[matches[1]]
	return "\"[query]\" matches several things: [describe_candidates(matches)]. Use a longer or exact name, or give \"x,y\"."

/// Returns the thing a handle names if this tool can read it and the viewer sees its tile, else error text. handled is the result of lookup_handle.
/datum/ai_api_tool/awareness/engineering/proc/resolve_handled(mob/living/silicon/viewer, handled)
	if(istext(handled))
		return handled
	var/atom/thing = handled
	if(!is_target(thing))
		return "[thing.name] is not something this tool can read. [get_target_hint()]"
	var/turf/place = get_turf(thing)
	var/turf/origin = get_turf(viewer.ai_api_view_origin())
	if(!place || place.z != origin?.z || !can_see_tile(viewer, place))
		return "[thing.name] is out of your view now, so you cannot read it. Move your eye or body near it, or search again for a fresh handle."
	return thing

/// Returns whether the viewer can see a turf: an AI through any camera, a cyborg with its own eyes.
/datum/ai_api_tool/awareness/engineering/proc/can_see_tile(mob/living/silicon/viewer, turf/tile)
	if(isAI(viewer))
		return GLOB.cameranet.checkTurfVis(tile)
	return tile in view(viewer)

/// Returns the thing this tool can read on the tile at x,y on the level the viewer looks at, or text for an error.
/datum/ai_api_tool/awareness/engineering/proc/resolve_at(mob/living/silicon/viewer, x, y)
	var/turf/origin = get_turf(viewer.ai_api_view_origin())
	var/turf/tile = locate(x, y, origin.z)
	if(!tile)
		return "(x,y) = ([x],[y]) is outside the map."
	if(!can_see_tile(viewer, tile))
		return "No camera covers ([x],[y]), so you cannot read there. Pick a tile in a camera-covered room."
	var/found
	for(var/atom/thing as anything in tile.contents)
		if(!is_target(thing))
			continue
		if(!found || istype(thing, /obj/machinery/atmospherics/components))
			found = thing
	return found || "Nothing this tool can read is on ([x],[y]). [get_target_hint()]"

/// Finds a device by name anywhere a camera covers, when the eye's view had no match. Returns the thing or text for an error.
/datum/ai_api_tool/awareness/engineering/proc/resolve_in_cameras(mob/living/silicon/viewer, query)
	var/list/candidates = list()
	var/turf/origin = get_turf(viewer.ai_api_view_origin())
	for(var/obj/machinery/machine as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/atmospherics/components) + SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/meter))
		if(machine.z != origin.z || !is_target(machine) || !can_see_tile(viewer, get_turf(machine)))
			continue
		candidates["[machine.name] ([machine.x],[machine.y])"] = machine
	var/list/matches = find_matches(assoc_to_keys(candidates), query)
	if(!length(matches))
		return "Nothing called \"[query]\" that this tool can read is in your view or in a camera-covered place. [get_target_hint()] You can also give \"x,y\"."
	if(length(matches) > 1)
		return "\"[query]\" matches several things: [describe_candidates(matches)]. Use a longer name or give \"x,y\"."
	return candidates[matches[1]]

/// Returns the names of the areas of everything the viewer sees, as an assoc list of area name to area.
/datum/ai_api_tool/awareness/engineering/proc/get_visible_areas(mob/living/silicon/viewer)
	var/list/areas = list()
	var/list/labelled = get_named_view(viewer)
	for(var/label in labelled)
		var/area/seen_area = get_area(labelled[label])
		var/area_name = ai_api_display_name(seen_area?.name)
		if(seen_area && !areas[area_name])
			areas[area_name] = seen_area
	return areas

/// Returns the checks every engineering tool starts with: the viewer, or an error result if it cannot act. Returns the viewer on success.
/datum/ai_api_tool/awareness/engineering/proc/get_ready_viewer(datum/ai_api_brain/brain)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/problem = get_problem(viewer)
	if(problem)
		return error(problem)
	return viewer

/// Returns the text for a gas mixture: pressure, temperature, amount and the share of each gas, as an analyzer shows them.
/datum/ai_api_tool/awareness/engineering/proc/describe_mix(datum/gas_mixture/air)
	if(!air)
		return "no gas"
	var/total_moles = air.total_moles()
	var/volume = air.return_volume()
	if(total_moles <= 0)
		return "empty, volume [volume] L"
	var/list/shares = list()
	for(var/gas_path, amount in air.moles)
		if(amount / total_moles >= AI_API_ENG_MIN_GAS_FRACTION)
			shares[gas_path] = amount
	shares = sortTim(shares, GLOBAL_PROC_REF(cmp_numeric_dsc), TRUE)
	var/list/cached_gas_name = GAS_META[META_GAS_NAME]
	var/list/gas_texts = list()
	for(var/gas_path in shares)
		if(length(gas_texts) >= AI_API_ENG_MAX_GASES)
			break
		gas_texts += "[cached_gas_name[gas_path]] [round(shares[gas_path] / total_moles * 100, AI_API_ENG_ROUND)]%"
	var/temperature = air.return_temperature()
	return "[round(air.return_pressure(), AI_API_ENG_ROUND)] kPa, [round(temperature, AI_API_ENG_ROUND)] K ([round(temperature - T0C, AI_API_ENG_ROUND)] C), [round(total_moles, AI_API_ENG_ROUND)] mol in [volume] L: [gas_texts.Join(", ")]"

/// Returns the compass word for where a connected node lies from a device, or "unconnected" if there is none.
/datum/ai_api_tool/awareness/engineering/proc/describe_node_side(atom/device, atom/node)
	if(!node)
		return "unconnected"
	var/direction = get_dir(device, node)
	return direction ? dir2text(direction) : "same tile"

/// Returns the name of a thing followed by its handle, with no gap when it has no handle (no brain is playing the viewer).
/datum/ai_api_tool/awareness/engineering/proc/name_with_handle(mob/viewer, atom/thing)
	var/tag = handle_tag(viewer, thing)
	return tag ? "[thing.name] [tag]" : thing.name
