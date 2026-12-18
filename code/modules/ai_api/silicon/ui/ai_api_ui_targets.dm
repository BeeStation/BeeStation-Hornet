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
	var/datum/ai_api_scan/interactable/scan

/// Collects the AI's own interfaces and what its eye sees. Returns the datum.
/datum/ai_api_ui_targets/proc/collect(mob/living/silicon/ai/ai, need_eye = TRUE)
	collect_own(ai)
	if(need_eye)
		collect_seen(ai)
	return src

/// Collects the interfaces every AI has: bot control, the modular tablet and the crew monitor.
/datum/ai_api_ui_targets/proc/collect_own(mob/living/silicon/ai/ai)
	if(!ai.robot_control)
		ai.robot_control = new /datum/robot_control(ai)
	own[AI_API_UI_OWN_BOTS] = ai.robot_control
	if(ai.modularInterface)
		own[AI_API_UI_OWN_TABLET] = ai.modularInterface
	if(GLOB.crewmonitor)
		own[AI_API_UI_OWN_CREW] = GLOB.crewmonitor

/// Collects the machines and creatures in view that have an interface.
/datum/ai_api_ui_targets/proc/collect_seen(mob/living/silicon/ai/ai)
	scan = new
	scan.scan(ai)
	var/list/usable = list()
	for(var/atom/thing as anything in scan.mobs + scan.objects)
		var/datum/ai_api_ui_info/info = GLOB.ai_api_ui_registry.get_info(thing)
		if(info.has_actions() && !info.restricted)
			usable += thing
	seen = scan.label(usable)

/// Returns list(object, null) for the best match of query, or list(null, reason). Own names win over things in view.
/datum/ai_api_ui_targets/proc/find(query, datum/ai_api_tool/awareness/matcher)
	var/list/matches = matcher.find_matches(assoc_to_keys(own), query)
	if(length(matches) == 1)
		return list(own[matches[1]], null)
	matches = matcher.find_matches(assoc_to_keys(seen), query)
	if(!length(matches))
		return list(null, "Nothing called \"[query]\" with an interface is in view. Use list_interfaces.")
	if(length(matches) > 1)
		return list(null, "\"[query]\" matches several things: [matcher.describe_candidates(matches)]. Use a longer name.")
	return list(seen[matches[1]], null)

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
