/**
 * What the AI's eye can see right now, nearest first.
 *
 * Only turfs the camera net shows the AI are scanned, so static (unseen) areas are never described.
 */
/datum/ai_api_scan
	/// Visible living mobs, nearest first.
	var/list/mob/living/mobs = list()
	/// Visible notable objects, nearest first.
	var/list/obj/objects = list()
	/// Visible tiles with a fire.
	var/fire_tiles = 0
	/// Visible tiles with visible plasma gas.
	var/plasma_tiles = 0
	/// The turf the eye is on.
	var/turf/center

/// Scans around the viewer's eye (an AI) or body (a cyborg). Returns the scan.
/datum/ai_api_scan/proc/scan(mob/living/silicon/viewer)
	center = get_turf(viewer.ai_api_view_origin())
	if(!center)
		return src
	var/list/mobs_by_distance = new /list(AI_API_AWARE_LOOK_MAX_RANGE + 1)
	var/list/objects_by_distance = new /list(AI_API_AWARE_LOOK_MAX_RANGE + 1)
	for(var/turf/seen as anything in RANGE_TURFS(AI_API_AWARE_LOOK_MAX_RANGE, center))
		if(!can_see_turf(viewer, seen))
			continue
		var/ring = min(get_dist(center, seen), AI_API_AWARE_LOOK_MAX_RANGE) + 1
		scan_turf(viewer, seen, ring, mobs_by_distance, objects_by_distance)
	for(var/list/ring_mobs in mobs_by_distance) // Not as anything: empty rings are null, and list += null adds a null.
		mobs += ring_mobs
	for(var/list/ring_objects in objects_by_distance)
		objects += ring_objects
	return src

/// Sorts what is on one visible turf into the distance rings and counts hazards.
/datum/ai_api_scan/proc/scan_turf(mob/living/silicon/viewer, turf/seen, ring, list/mobs_by_distance, list/objects_by_distance)
	if(isopenturf(seen))
		var/turf/open/open_turf = seen
		if(open_turf.active_hotspot)
			fire_tiles++
	var/datum/gas_mixture/air = seen.return_air()
	if(air && air.moles[/datum/gas/plasma] >= MOLES_GAS_VISIBLE)
		plasma_tiles++
	for(var/atom/movable/thing as anything in seen)
		if(thing == viewer || thing.invisibility > viewer.see_invisible)
			continue
		if(isliving(thing))
			LAZYADD(mobs_by_distance[ring], thing)
		else if(is_notable_object(thing))
			LAZYADD(objects_by_distance[ring], thing)

/// Returns TRUE if the viewer can see the turf: the camera net shows it to the AI. A cyborg's scan overrides this.
/datum/ai_api_scan/proc/can_see_turf(mob/living/silicon/viewer, turf/seen)
	return GLOB.cameranet.checkTurfVis(seen)

/// Returns TRUE for objects worth telling the AI about: machines, and doors that are open.
/datum/ai_api_scan/proc/is_notable_object(atom/movable/thing)
	var/static/list/ignored_machines = typecacheof(list(/obj/machinery/camera, /obj/machinery/light, /obj/machinery/atmospherics))
	if(!istype(thing, /obj/machinery))
		return FALSE
	if(is_type_in_typecache(thing, ignored_machines))
		return FALSE
	if(istype(thing, /obj/machinery/door))
		var/obj/machinery/door/door = thing
		return !door.density
	return TRUE

/// Returns an assoc list of unique label to atom for the things, so a name can be matched back to a thing.
/datum/ai_api_scan/proc/label(list/things)
	var/list/labelled = list()
	for(var/atom/thing as anything in things)
		var/label = thing.name
		var/suffix = 1
		while(labelled[label])
			suffix++
			label = "[thing.name] ([suffix])"
		labelled[label] = thing
	return labelled
