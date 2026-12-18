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
		return istext(found) ? list(null, found) : list(found, null)
	var/list/at_spot = find_at_coords(query, matcher)
	if(at_spot)
		return at_spot
	var/list/matches = matcher.find_matches(assoc_to_keys(own), query)
	if(length(matches) == 1)
		return list(own[matches[1]], null)
	matches = matcher.find_matches(assoc_to_keys(seen), query)
	if(!length(matches))
		return list(null, "Nothing called \"[query]\" with an interface is in view or among your own. Call list_interfaces for valid names (yours: [english_list(assoc_to_keys(own))]), or move your eye closer.")
	if(length(matches) > 1)
		return list(null, "\"[query]\" matches several things: [matcher.describe_candidates(matches)]. Use a longer name.")
	return list(seen[matches[1]], null)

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
	if(!distance)
		return "at the eye"
	return "[distance] tile[distance == 1 ? "" : "s"] [dir2text(get_dir(scan.center, thing))]"

/**
 * A scan that also reports closed doors and every other machine, since any of them may have an interface.
 */
/datum/ai_api_scan/interactable

/datum/ai_api_scan/interactable/is_notable_object(atom/movable/thing)
	return istype(thing, /obj/machinery)
