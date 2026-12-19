/**
 * The interfaces the AI can name: its own, and the machines and creatures its eye can see.
 *
 * Only things the registry knows an interface for are listed. Whether the AI may really use one is decided later
 * by the bridge, with the object's own ui_status.
 */
/datum/ai_api_ui_targets
	/// The AI's own interfaces by name. Assoc list of name to object.
	var/list/own = list()
	/// Interfaces in view by unique label, nearest first. Assoc list of label to object.
	var/list/seen = list()
	/// The scan the seen list came from.
	var/datum/ai_api_scan/scan

/// Collects the AI's own interfaces and what its eye sees. Returns the datum.
/datum/ai_api_ui_targets/proc/collect(mob/living/silicon/viewer, need_eye = TRUE)
	RETURN_TYPE(/datum/ai_api_ui_targets)
	collect_own(viewer)
	if(need_eye)
		collect_seen(viewer)
	return src

/// Collects the interfaces the viewer has of its own: an AI's bot control, tablet and crew monitor, a cyborg's tablet.
/datum/ai_api_ui_targets/proc/collect_own(mob/living/silicon/viewer)
	own = viewer.ai_api_own_interfaces()

/// Collects the machines and creatures in view that have an interface.
/datum/ai_api_ui_targets/proc/collect_seen(mob/living/silicon/viewer)
	scan = viewer.ai_api_new_scan(interactable = TRUE)
	scan.scan(viewer)
	var/list/usable = list()
	for(var/atom/thing as anything in scan.mobs + scan.objects)
		var/datum/ai_api_ui_info/info = GLOB.ai_api_ui_registry.get_info(thing)
		if(info.has_actions() && !info.restricted)
			usable += thing
	seen = scan.label(usable)

/// Returns list(object, null) for the best match of query, or list(null, reason). Own names win over things in view.
/datum/ai_api_ui_targets/proc/find(query, datum/ai_api_tool/awareness/matcher, mob/living/silicon/viewer)
	var/handled = matcher.lookup_handle(viewer, query)
	if(!isnull(handled))
		var/found = matcher.find_handled(handled, seen, "thing with an interface")
		if(istext(found) && !istext(handled) && is_type_in_list(handled, AI_API_AREA_DEVICE_TYPES))
			return list(handled, null) // An APC or air alarm that an area name listed, which the eye may not see.
		if(istext(found) && !istext(handled) && !GLOB.ai_api_ui_registry.get_info(handled).has_actions())
			return list(null, describe_no_interface(handled))
		return istext(found) ? list(null, found) : list(found, null)
	var/list/at_spot = find_at_coords(query, matcher)
	if(at_spot)
		return at_spot
	var/list/matches = matcher.find_matches(assoc_to_keys(own), query)
	if(length(matches) == 1)
		return list(own[matches[1]], null)
	matches = matcher.find_matches(assoc_to_keys(seen), query)
	if(!length(matches))
		var/list/in_area = find_in_area(query, matcher, viewer)
		if(in_area)
			return in_area
		var/obj/machinery/elsewhere = isAI(viewer) ? find_unseen(query, matcher) : null
		if(elsewhere && matcher.follow_eye_to(viewer, elsewhere))
			collect_seen(viewer) // The eye moved, so the view is a new one.
			matches = matcher.find_matches(assoc_to_keys(seen), query)
			if(length(matches) == 1)
				return list(seen[matches[1]], null)
		return list(null, "Nothing called \"[query]\" with an interface is in view or among your own. Call list_interfaces for valid names (yours: [english_list(assoc_to_keys(own))]), or name an area (its APC or air alarm), or give a #handle or \"x,y\" and the eye goes there.")
	if(length(matches) > 1)
		return list(null, "\"[query]\" matches several things: [matcher.describe_candidates(matches)]. Use a longer name.")
	return list(seen[matches[1]], null)

/// Returns the reason a thing that no interface list names is not usable here: it has no interface at all, whatever the eye sees.
/datum/ai_api_ui_targets/proc/describe_no_interface(atom/thing)
	return "[ai_api_display_name(thing.name)] has no interface, so the interface tools cannot use it, in view or not. If a click works on it (an emitter, a valve, a button), use ai_click, or cyborg_click beside it."

/// Returns the one machine with an interface on a tile that the query names and the eye does not see, or null if none or several are. Only an AI's eye can go to one.
/datum/ai_api_ui_targets/proc/find_unseen(query, datum/ai_api_tool/awareness/matcher)
	var/obj/machinery/found
	for(var/obj/machinery/machine as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery))
		if(QDELETED(machine) || !isturf(machine.loc) || !length(matcher.find_matches(list(machine.name), query)))
			continue
		var/datum/ai_api_ui_info/info = GLOB.ai_api_ui_registry.get_info(machine)
		if(!info.has_actions() || info.restricted)
			continue
		if(found)
			return null
		found = machine
	return found

/// Returns list(object, null) or list(null, reason) if the query names an area with APCs or air alarms, else null. Several are listed with handles.
/datum/ai_api_ui_targets/proc/find_in_area(query, datum/ai_api_tool/awareness/matcher, mob/living/silicon/viewer)
	var/list/devices = list()
	for(var/obj/machinery/device as anything in matcher.find_devices_by_area(query, AI_API_AREA_DEVICE_TYPES))
		var/datum/ai_api_ui_info/info = GLOB.ai_api_ui_registry.get_info(device)
		if(info.has_actions() && !info.restricted)
			devices += device
	if(length(devices) == 1)
		return list(devices[1], null)
	var/datum/ai_api_brain/brain = viewer.get_ai_api_brain()
	if(length(devices) > 1 && brain)
		return list(null, "\"[query]\" is an area with [length(devices)] interfaces: [matcher.describe_area_devices(brain, devices)]. Call again with one #handle as target.")
	return null

/// Returns list(object, null) or list(null, reason) for a query written as "x,y", or null if it is not coordinates. Only things in view on that tile are found.
/datum/ai_api_ui_targets/proc/find_at_coords(query, datum/ai_api_tool/awareness/matcher)
	var/turf/center = scan?.center
	var/turf/spot = center ? ai_api_parse_coords(query, center.z) : null
	if(!spot)
		return null
	var/list/here = list()
	for(var/label in seen)
		if(get_turf(seen[label]) == spot)
			here += label
	if(length(here) == 1)
		return list(seen[here[1]], null)
	if(!length(here))
		return list(null, "Nothing with an interface at [ai_api_coord_text(spot)] is in view. Call list_interfaces for what is in view, or name the thing.")
	return list(null, "Several things with an interface are at [ai_api_coord_text(spot)]: [matcher.describe_candidates(here)]. Use a name or a handle.")

/// Returns where a thing in view is relative to the eye, as text.
/datum/ai_api_ui_targets/proc/describe_position(atom/thing)
	var/distance = get_dist(scan.center, thing)
	if(distance <= 0)
		return "at the eye"
	return "[distance] tile[distance == 1 ? "" : "s"] [dir2text(get_dir(scan.center, thing))]"

/**
 * A scan that also reports closed doors and every other machine, since any of them may have an interface.
 */
/datum/ai_api_scan/interactable

/datum/ai_api_scan/interactable/is_notable_object(atom/movable/thing)
	return istype(thing, /obj/machinery)
