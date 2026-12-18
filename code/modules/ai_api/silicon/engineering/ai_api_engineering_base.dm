/**
 * Shared code of the engineering tools: eyes for pipes, gases and the supermatter.
 *
 * Read-only. A tool only reads what the viewer could see through its cameras (an AI) or its own eyes (a cyborg),
 * found with the same scan and names as look and examine. The cyborg's tools override the viewer hooks.
 * Not offered to the model itself, only its subtypes are.
 */
/datum/ai_api_tool/awareness/engineering

/// Returns the things the viewer sees by name, as an assoc list of label to thing. Nearest first.
/datum/ai_api_tool/awareness/engineering/proc/get_named_view(mob/living/silicon/viewer)
	var/datum/ai_api_scan/scan = viewer.ai_api_new_scan()
	return scan.label(scan.collect_all(viewer, AI_API_AWARE_SEARCH_MAX_RANGE))

/// Returns TRUE if the thing is something this tool can take as a target. Subtypes override.
/datum/ai_api_tool/awareness/engineering/proc/is_target(atom/thing)
	return FALSE

/// Returns what the model should do when it names nothing usable. Subtypes say what kind of thing they take.
/datum/ai_api_tool/awareness/engineering/proc/get_target_hint()
	return "Call look or search_view for the name of a device you can see."

/**
 * Finds the visible target the query names.
 *
 * Returns the thing, or text for an error the model can act on: nothing matched, or several did.
 */
/datum/ai_api_tool/awareness/engineering/proc/resolve_target(mob/living/silicon/viewer, query)
	var/list/labelled = get_named_view(viewer)
	var/list/candidates = list()
	for(var/label in labelled)
		if(is_target(labelled[label]))
			candidates[label] = labelled[label]
	var/list/matches = find_matches(assoc_to_keys(candidates), query)
	if(!length(matches))
		return "Nothing called \"[query]\" that this tool can read is in your view. [get_target_hint()]"
	if(length(matches) > 1)
		return "\"[query]\" matches several things: [describe_candidates(matches)]. Use a longer or exact name."
	return candidates[matches[1]]

/// Returns the names of the areas of everything the viewer sees, as an assoc list of area name to area.
/datum/ai_api_tool/awareness/engineering/proc/get_visible_areas(mob/living/silicon/viewer)
	var/list/areas = list()
	var/list/labelled = get_named_view(viewer)
	for(var/label in labelled)
		var/area/seen_area = get_area(labelled[label])
		if(seen_area && !areas[seen_area.name])
			areas[seen_area.name] = seen_area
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
