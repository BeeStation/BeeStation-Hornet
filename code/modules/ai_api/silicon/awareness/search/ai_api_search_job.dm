/**
 * One camera_search, run a chunk at a time by SSai_api_work.
 *
 * It copies the list of its kind when it starts, then looks at step_budget things per run_step(). A thing is a hit when
 * it is on a station level turf a working camera shows, and its name, equipment and area fit what was asked. The
 * first AI_API_SEARCH_MAX_RESULTS hits are kept and the rest only counted. When the job ends, the results go to the
 * brain that asked as an event.
 */
/datum/ai_api_work/entity_search
	/// The AI that looks, for what it can see and its handles.
	var/mob/living/silicon/ai/viewer
	/// The tool that started the search, which knows how to read gear and write handles.
	var/datum/ai_api_tool/awareness/camera_search/searcher
	/// The kind searched, one of AI_API_SEARCH_KINDS.
	var/kind
	/// The word of the machine type searched (a key of AI_API_SEARCH_MACHINE_TYPES), or null.
	var/machine_word
	/// What the model asked for, as text for the answer.
	var/criteria_text
	/// Alternatives a name must contain one of. Empty for any name.
	var/list/name_terms = list()
	/// Alternatives a worn or held item name must contain one of. Empty for any equipment.
	var/list/equipment_terms = list()
	/// The areas a thing must be in. Empty for anywhere.
	var/list/area/areas = list()
	/// The things still to look at: a copy of the global list of the kind.
	var/list/candidates = list()
	/// The place in candidates of the next thing to look at.
	var/next_index = 1
	/// The first AI_API_SEARCH_MAX_RESULTS hits.
	var/list/atom/movable/matches = list()
	/// The things already counted, so one reached twice (a person with two implants) counts once.
	var/list/seen = list()
	/// Every hit, including those past the cap.
	var/total_found = 0

/// Fills the search in and takes the copy of the list it will walk. Returns FALSE if the kind has no list.
/datum/ai_api_work/entity_search/proc/setup(datum/ai_api_brain/brain, datum/ai_api_tool/awareness/camera_search/tool, mob/living/silicon/ai/looking, search_kind, list/names, list/equipment, list/in_areas, criteria, machine_word)
	var/list/source = ai_api_search_source(search_kind, machine_word)
	if(isnull(source))
		return FALSE
	owner = brain
	searcher = tool
	viewer = looking
	kind = search_kind
	src.machine_word = machine_word
	name_terms = names
	equipment_terms = equipment
	areas = in_areas
	criteria_text = criteria
	candidates = source
	on_done = CALLBACK(src, PROC_REF(deliver))
	return TRUE

/datum/ai_api_work/entity_search/Destroy()
	viewer = null
	searcher = null
	candidates = null
	matches = null
	areas = null
	seen = null
	return ..()

/datum/ai_api_work/entity_search/run_step()
	var/last_index = min(next_index + step_budget - 1, length(candidates))
	for(var/index in next_index to last_index)
		consider(candidates[index])
	next_index = max(last_index + 1, next_index)
	return next_index > length(candidates)

/// Counts the entry as a hit if it fits what was asked, cheapest checks first and the camera check last. An entry may stand for an atom, see ai_api_search_resolve().
/datum/ai_api_work/entity_search/proc/consider(entry)
	var/atom/movable/thing = ai_api_search_resolve(entry)
	if(!thing || QDELETED(thing) || !is_exposed(thing) || !fits_kind(thing))
		return
	if(!fits_name(thing) || !fits_area(thing) || !fits_equipment(thing))
		return
	if(!is_in_sight(thing))
		return
	if(seen[thing])
		return
	seen[thing] = TRUE
	total_found++
	if(length(matches) < AI_API_SEARCH_MAX_RESULTS)
		matches += thing

/// Returns TRUE if the thing is what the kind says beyond being on its list: a corpse is a dead creature, and a machine search leaves out the pipes unless it asked for a type.
/datum/ai_api_work/entity_search/proc/fits_kind(atom/movable/thing)
	switch(kind)
		if(AI_API_SEARCH_KIND_CORPSE)
			var/mob/living/creature = thing
			return istype(creature) && creature.stat == DEAD
		if(AI_API_SEARCH_KIND_MACHINE)
			return machine_word || !istype(thing, /obj/machinery/atmospherics)
	return TRUE

/// Returns TRUE if the thing lies on a turf, or is worn or held in a slot an examine shows by a mob that does. Never what is in a container, a pocket, a bag, a locker or a mech.
/datum/ai_api_work/entity_search/proc/is_exposed(atom/movable/thing)
	if(isturf(thing.loc))
		return TRUE
	var/mob/living/carbon/carrier = thing.loc
	if(!istype(carrier) || !isturf(carrier.loc))
		return FALSE
	return !!(thing in searcher.get_search_gear(carrier))

/// Returns TRUE if the thing's name holds one of the name terms, or no name was asked for.
/datum/ai_api_work/entity_search/proc/fits_name(atom/movable/thing)
	return ai_api_search_name_has_term(thing.name, name_terms)

/// Returns TRUE if the thing is in one of the areas, or no area was asked for.
/datum/ai_api_work/entity_search/proc/fits_area(atom/movable/thing)
	return !length(areas) || (get_area(thing) in areas)

/// Returns TRUE if no equipment was asked for, or the thing is a person wearing or holding something with one of the terms in its name.
/datum/ai_api_work/entity_search/proc/fits_equipment(atom/movable/thing)
	if(!length(equipment_terms))
		return TRUE
	if(!iscarbon(thing))
		return FALSE
	for(var/obj/item/gear in searcher.get_search_gear(thing)) // Typed without as anything, so empty slots are skipped.
		if(ai_api_search_name_has_term(gear.name, equipment_terms))
			return TRUE
	return FALSE

/// Returns TRUE if the AI sees the thing now: a station level, not invisible, and its tile shown by the camera net.
/datum/ai_api_work/entity_search/proc/is_in_sight(atom/movable/thing)
	var/turf/spot = get_turf(thing)
	if(!spot || !is_viewable_level(spot))
		return FALSE
	if(thing.invisibility > viewer.see_invisible || thing.alpha == 0)
		return FALSE
	return is_turf_shown(spot)

/// Returns TRUE if the turf is on a level the AI can view: the station or the mining level. Overridden by tests, whose floor is on neither.
/datum/ai_api_work/entity_search/proc/is_viewable_level(turf/spot)
	return is_station_level(spot.z) || is_mining_level(spot.z)

/// Returns TRUE if a working camera shows the AI the turf. Overridden by tests.
/datum/ai_api_work/entity_search/proc/is_turf_shown(turf/spot)
	return GLOB.cameranet.checkTurfVis(spot)

/// Tells the brain what the search found, or why it ended. Called by the subsystem through on_done.
/datum/ai_api_work/entity_search/proc/deliver(datum/ai_api_work/entity_search/finished)
	var/datum/ai_api_brain/brain = owner
	if(QDELETED(brain) || QDELETED(viewer))
		return
	var/priority = total_found ? AI_API_PRIORITY_URGENT : AI_API_PRIORITY_NORMAL
	brain.queue_event_with_priority(AI_API_EVENT_TOOL_DONE, describe_result(), priority)

/// Returns the answer the brain reads: how many were found, then one line per hit.
/datum/ai_api_work/entity_search/proc/describe_result()
	if(error_text)
		return "camera_search ([criteria_text]) did not finish: [error_text] Call camera_search again."
	if(!total_found)
		return "camera_search ([criteria_text]): nothing the cameras show matches. They only show lit, camera-covered places: try a wider name or equipment, another kind, or search again in a minute."
	var/list/lines = list("camera_search ([criteria_text]): [total_found] found[total_found > length(matches) ? ", showing the first [length(matches)]. Narrow it with name, equipment or area for the rest" : ""]. Pass a #handle to camera_track, camera_goto and the other target tools.")
	for(var/atom/movable/thing as anything in matches)
		if(!QDELETED(thing))
			lines += searcher.describe_hit(viewer, thing, kind)
	return lines.Join("\n")
