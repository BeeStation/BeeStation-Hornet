// Game checks about a place or a machine.

/// Done when an area has power on every channel.
/datum/ai_api_job_check/area_powered
	kind = AI_API_JOB_CHECK_POWER
	help = "check {kind: area_powered, target: an area name}"
	/// The area, weakly held.
	var/datum/weakref/area_ref

/datum/ai_api_job_check/area_powered/Destroy()
	area_ref = null
	return ..()

/datum/ai_api_job_check/area_powered/setup(datum/ai_api_tool/tool, datum/ai_api_brain/silicon/brain, list/input)
	var/query = get_target_text(tool, input)
	if(!query)
		return missing_target_text(tool, input)
	var/list/candidates = list()
	var/list/names = list()
	for(var/area/candidate as anything in get_sorted_areas())
		if(candidate.apc)
			candidates += candidate
			names += candidate.name
	var/list/hits = ai_api_watch_match(names, query)
	if(!length(hits))
		return "No area with an APC is called [tool.echo_text(query)]. Use an area name as area_info shows it."
	var/chosen = names[hits[1]]
	for(var/index in hits)
		if(names[index] != chosen)
			return "[tool.echo_text(query)] matches several areas: [ai_api_job_list_names(brain, names, hits)]. Use a longer or exact area name."
	var/area/found = candidates[hits[1]]
	area_ref = WEAKREF(found)
	label = brain.escape_untrusted_text(found.name, AI_API_JOB_MAX_TARGET)
	return null

/datum/ai_api_job_check/area_powered/get_state()
	var/area/found = area_ref?.resolve()
	if(QDELETED(found) || !found.apc)
		return AI_API_CHECK_GONE
	var/powered = found.powered(AREA_USAGE_EQUIP) && found.powered(AREA_USAGE_LIGHT) && found.powered(AREA_USAGE_ENVIRON)
	return powered ? AI_API_CHECK_MET : AI_API_CHECK_PENDING

/datum/ai_api_job_check/area_powered/get_met_text()
	return "[label] has power."

/datum/ai_api_job_check/area_powered/get_gone_text()
	return "[label] has no APC any more."

/// Done when an airlock is bolted.
/datum/ai_api_job_check/door_bolted
	kind = AI_API_JOB_CHECK_BOLTED
	help = "check {kind: door_bolted, target: a #handle, or x,y of the airlock}"
	/// The airlock, weakly held.
	var/datum/weakref/door_ref

/datum/ai_api_job_check/door_bolted/Destroy()
	door_ref = null
	return ..()

/datum/ai_api_job_check/door_bolted/setup(datum/ai_api_tool/tool, datum/ai_api_brain/silicon/brain, list/input)
	var/query = get_target_text(tool, input)
	if(!query)
		return missing_target_text(tool, input)
	var/mob/living/silicon/viewer = brain.pawn
	var/found = tool.lookup_handle(viewer, query)
	if(isnull(found))
		var/turf/origin = get_turf(viewer.ai_api_view_origin())
		var/turf/spot = origin ? ai_api_parse_coords(query, origin.z) : null
		if(!spot)
			return "[tool.echo_text(query)] is not a door handle or coordinates. Give the #handle a listing showed, or \"x,y\" on your level."
		found = ai_api_door_on_tile(spot)
		if(!found)
			return "No door at [ai_api_coord_text(spot)]. Check the coordinates with look."
	if(istext(found))
		return found
	if(!istype(found, /obj/machinery/door/airlock))
		return "[tool.echo_text(query)] is not an airlock, so it cannot be bolted."
	var/obj/machinery/door/airlock/door = found
	door_ref = WEAKREF(door)
	label = "[brain.escape_untrusted_text(door.name, AI_API_JOB_MAX_TARGET)] [ai_api_coord_text(door)]"
	return null

/datum/ai_api_job_check/door_bolted/get_state()
	var/obj/machinery/door/airlock/door = door_ref?.resolve()
	if(QDELETED(door))
		return AI_API_CHECK_GONE
	return door.locked ? AI_API_CHECK_MET : AI_API_CHECK_PENDING

/datum/ai_api_job_check/door_bolted/get_met_text()
	return "[label] is bolted."

/datum/ai_api_job_check/door_bolted/get_gone_text()
	return "[label] no longer exists."

/// Done when no step of the supermatter startup checklist is MISSING or WARNING.
/datum/ai_api_job_check/supermatter_checklist_done
	kind = AI_API_JOB_CHECK_SUPERMATTER
	help = "check {kind: supermatter_checklist_done}"
	interval = AI_API_JOB_SUPERMATTER_CHECK_INTERVAL
	/// The crystal whose engine is checked, weakly held.
	var/datum/weakref/crystal_ref

/datum/ai_api_job_check/supermatter_checklist_done/Destroy()
	crystal_ref = null
	return ..()

/datum/ai_api_job_check/supermatter_checklist_done/setup(datum/ai_api_tool/tool, datum/ai_api_brain/silicon/brain, list/input)
	for(var/obj/machinery/power/supermatter_crystal/crystal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/supermatter_crystal))
		if(!crystal.include_in_cims || !isturf(crystal.loc) || !is_station_level(crystal.z))
			continue
		crystal_ref = WEAKREF(crystal)
		label = "the supermatter in [brain.escape_untrusted_text(get_area_name(crystal, TRUE), AI_API_JOB_MAX_TARGET)]"
		return null
	return "The station has no supermatter crystal to check."

/datum/ai_api_job_check/supermatter_checklist_done/get_state()
	var/obj/machinery/power/supermatter_crystal/crystal = crystal_ref?.resolve()
	if(QDELETED(crystal))
		return AI_API_CHECK_GONE
	var/datum/ai_api_sm_checker/checker = new(new /datum/ai_api_sm_engine(crystal))
	for(var/datum/ai_api_sm_step/step as anything in checker.run_checks())
		if(step.status != AI_API_SM_DONE)
			return AI_API_CHECK_PENDING
	return AI_API_CHECK_MET

/datum/ai_api_job_check/supermatter_checklist_done/get_met_text()
	return "Every step of the checklist for [label] is DONE."

/datum/ai_api_job_check/supermatter_checklist_done/get_gone_text()
	return "[label] no longer exists."
