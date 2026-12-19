/**
 * One area_search, run a chunk at a time by SSai_api_work.
 *
 * It walks a list of turfs, step_budget turfs per run_step(). Each turf's objects are checked against the kind and the
 * name; with containers on, the contents of closed unlocked lockers, crates and storage items are checked too, one
 * level deep. Creatures are never searched, nor what they carry. The first AI_API_AREA_SEARCH_MAX_RESULTS hits are kept
 * and the rest counted. When the job ends, the hits go to the brain that asked as an event.
 */
/datum/ai_api_work/area_search
	/// The silicon that searches, for what it can see and its handles.
	var/mob/living/silicon/viewer
	/// The tool that started the search, which writes the lines of the answer.
	var/datum/ai_api_tool/awareness/area_search/searcher
	/// The kind searched, one of AI_API_AREA_SEARCH_KINDS.
	var/kind
	/// The typepaths of the kind.
	var/list/kind_types = list()
	/// Alternatives a name must contain one of. Empty for any name.
	var/list/name_terms = list()
	/// TRUE to look inside closed, unlocked containers too.
	var/containers = FALSE
	/// TRUE if a turf must be shown by the camera net to be searched (the AI), FALSE if the searcher is there itself (a cyborg).
	var/require_camera = FALSE
	/// What the model asked for, as text for the answer.
	var/criteria_text
	/// The turfs still to walk: a copy of the area's turfs on the level.
	var/list/turfs = list()
	/// The place in turfs of the next one to look at.
	var/next_index = 1
	/// The first AI_API_AREA_SEARCH_MAX_RESULTS hits.
	var/list/obj/matches = list()
	/// What holds each hit that is inside a locker, crate or bag, by hit. A hit on the floor has no entry.
	var/list/obj/holders = list()
	/// Every hit, including those past the cap.
	var/total_found = 0
	/// Turfs that were looked at.
	var/turfs_searched = 0
	/// Turfs skipped because no camera showed them.
	var/turfs_out_of_view = 0

/// Fills the search in. Returns FALSE if the kind is not one of AI_API_AREA_SEARCH_KINDS.
/datum/ai_api_work/area_search/proc/setup(datum/ai_api_brain/brain, datum/ai_api_tool/awareness/area_search/tool, mob/living/silicon/looking, search_kind, list/names, look_inside, list/area_turfs, criteria, camera_needed)
	var/list/known_kinds = AI_API_AREA_SEARCH_KIND_TYPES
	if(!islist(known_kinds[search_kind]))
		return FALSE
	owner = brain
	searcher = tool
	viewer = looking
	kind = search_kind
	kind_types = known_kinds[search_kind]
	name_terms = names
	containers = look_inside
	turfs = area_turfs.Copy()
	criteria_text = criteria
	require_camera = camera_needed
	step_budget = AI_API_AREA_SEARCH_TURFS_PER_STEP
	on_done = CALLBACK(src, PROC_REF(deliver))
	return TRUE

/datum/ai_api_work/area_search/Destroy()
	viewer = null
	searcher = null
	turfs = null
	matches = null
	holders = null
	return ..()

/datum/ai_api_work/area_search/run_step()
	var/last_index = min(next_index + step_budget - 1, length(turfs))
	for(var/index in next_index to last_index)
		search_turf(turfs[index])
	next_index = max(last_index + 1, next_index)
	return next_index > length(turfs)

/// Looks at the objects on one turf, and into the closed containers among them if asked.
/datum/ai_api_work/area_search/proc/search_turf(turf/spot)
	if(!istype(spot))
		return
	if(require_camera && !is_turf_shown(spot))
		turfs_out_of_view++
		return
	turfs_searched++
	for(var/obj/thing in spot) // Typed, so creatures are skipped, and nothing they carry is looked at.
		consider(thing, null)
		if(containers && ai_api_area_search_is_open_container(thing))
			for(var/obj/inner in thing.contents)
				consider(inner, thing)

/// Counts the object as a hit if it is the kind, visible and its name fits.
/datum/ai_api_work/area_search/proc/consider(obj/thing, obj/holder)
	if(QDELETED(thing) || !ai_api_area_search_is_kind(thing, kind_types))
		return
	if(thing.invisibility > viewer.see_invisible || thing.alpha == 0)
		return
	if(!ai_api_search_name_has_term(thing.name, name_terms))
		return
	total_found++
	if(length(matches) >= AI_API_AREA_SEARCH_MAX_RESULTS)
		return
	matches += thing
	if(holder)
		holders[thing] = holder

/// Returns TRUE if a working camera shows the AI the turf. Overridden by tests, whose floor has no camera.
/datum/ai_api_work/area_search/proc/is_turf_shown(turf/spot)
	return ai_api_turf_covered(spot)

/// Tells the brain what the search found, or why it ended. Called by the subsystem through on_done.
/datum/ai_api_work/area_search/proc/deliver(datum/ai_api_work/area_search/finished)
	var/datum/ai_api_brain/brain = owner
	if(QDELETED(brain) || QDELETED(viewer))
		return
	var/priority = total_found ? AI_API_PRIORITY_URGENT : AI_API_PRIORITY_NORMAL
	brain.queue_event_with_priority(AI_API_EVENT_TOOL_DONE, describe_result(), priority)

/// Returns the answer the brain reads: how many were found, how much was out of view, then one line per hit.
/datum/ai_api_work/area_search/proc/describe_result()
	if(error_text)
		return "area_search ([criteria_text]) did not finish: [error_text] Call area_search again."
	var/view_note = turfs_out_of_view ? " [turfs_out_of_view] of [turfs_out_of_view + turfs_searched] tiles were out of camera view and not searched." : ""
	if(!total_found)
		return "area_search ([criteria_text]): none found.[view_note][containers ? "" : " Add containers=true to look in closed lockers, crates and bags."]"
	var/list/lines = list("area_search ([criteria_text]): [total_found] found[total_found > length(matches) ? ", showing the first [length(matches)]. Narrow it with name" : ""].[view_note] Pass a #handle to the target tools.")
	for(var/obj/thing as anything in matches)
		if(!QDELETED(thing))
			lines += searcher.describe_hit(viewer, thing, holders[thing])
	return lines.Join("\n")
