/**
 * Finds the needs of the station and puts them on the board.
 *
 * One sweep over the station's own areas finds breaches, damaged windows and messes. Crew, APCs and the supermatter
 * come from their own lists. Each finding is added with add_need(), which keeps one need per thing.
 */

/// Looks at the whole station and adds a need for everything that wants work.
/datum/ai_api_needs_board/proc/scan_station()
	scan_crew()
	scan_apcs()
	scan_supermatter()
	scan_areas()

/// Adds needs for hurt crew and for people to drag to Medbay: the critical and the dead outside it.
/datum/ai_api_needs_board/proc/scan_crew()
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(!isturf(person.loc) || !is_station_level(person.z))
			continue
		var/state = get_person_state(person)
		if(!state)
			continue
		var/name = copytext(strip_html_simple(person.real_name), 1, AI_API_ROUNDS_MAX_TEXT + 1)
		var/area/here = get_area(person)
		var/in_medbay = istype(here, /area/station/medical)
		if(person.stat != DEAD)
			add_need(AI_API_NEED_MEDICAL, "[name] is [state] in [here?.name]", person, AI_API_NEED_MODELS_MEDICAL)
		if(!in_medbay && (person.stat != CONSCIOUS))
			add_need(AI_API_NEED_HAULING, "Drag [name] ([person.stat == DEAD ? "dead" : "critical"]) from [here?.name] to Medbay", person, list())

/// Returns "dead", "critical" or "injured" for a person who needs help, or null for a person who does not.
/datum/ai_api_needs_board/proc/get_person_state(mob/living/carbon/human/person)
	if(person.stat == DEAD)
		return "dead"
	if(person.stat != CONSCIOUS)
		return "critical"
	var/total_damage = person.getBruteLoss() + person.getFireLoss() + person.getToxLoss() + person.getOxyLoss()
	return total_damage >= AI_API_ROUNDS_INJURED_DAMAGE ? "injured" : null

/// Adds a need for each APC with no cell or a nearly empty one.
/datum/ai_api_needs_board/proc/scan_apcs()
	for(var/obj/machinery/power/apc/apc as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/apc))
		if(!is_station_level(apc.z) || !isturf(apc.loc))
			continue
		var/problem = !apc.cell ? "has no cell" : (apc.cell.percent() < AI_API_NEEDS_APC_LOW_PERCENT ? "is nearly out of charge" : null)
		if(problem)
			add_need(AI_API_NEED_ENGINEERING, "APC in [get_area_name(apc, TRUE)] [problem]", apc, AI_API_NEED_MODELS_ENGINEERING)

/// Adds a need for each supermatter checklist step that is a warning.
/datum/ai_api_needs_board/proc/scan_supermatter()
	for(var/obj/machinery/power/supermatter_crystal/crystal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/supermatter_crystal))
		if(!crystal.include_in_cims || !isturf(crystal.loc) || !is_station_level(crystal.z))
			continue
		var/datum/ai_api_sm_checker/checker = new(new /datum/ai_api_sm_engine(crystal), TRUE)
		var/warnings = 0
		for(var/datum/ai_api_sm_step/step as anything in checker.run_checks())
			if(step.status == AI_API_SM_WARNING && warnings++ < AI_API_ROUNDS_MAX_LISTED)
				add_need(AI_API_NEED_ENGINEERING, "Supermatter checklist warning in [get_area_name(crystal, TRUE)]: [step.name]", crystal, AI_API_NEED_MODELS_ENGINEERING)

/// Sweeps the turfs of the station's areas for breaches, damaged windows and messes.
/datum/ai_api_needs_board/proc/scan_areas()
	for(var/area/station_area as anything in GLOB.areas)
		if(!istype(station_area, /area/station) || istype(station_area, /area/station/solars) || station_area.outdoors)
			continue
		var/open_tiles = 0
		var/turf/first_open
		for(var/turf/place as anything in station_area.get_turfs_from_all_zlevels())
			if(!is_station_level(place.z))
				continue
			if(isspaceturf(place))
				open_tiles++
				first_open ||= place
				continue
			scan_turf_contents(place, station_area)
		if(open_tiles)
			add_need(AI_API_NEED_ENGINEERING, "Hull breach in [station_area.name]: [open_tiles] open tile[open_tiles == 1 ? "" : "s"]", first_open, AI_API_NEED_MODELS_ENGINEERING)

/// Adds a need for each damaged window and each mess on the turf.
/datum/ai_api_needs_board/proc/scan_turf_contents(turf/place, area/station_area)
	for(var/atom/thing as anything in place.contents)
		if(istype(thing, /obj/structure/window))
			if(thing.get_integrity_percentage() * 100 < AI_API_NEEDS_DAMAGED_PERCENT)
				add_need(AI_API_NEED_ENGINEERING, "Damaged window in [station_area.name]", thing, AI_API_NEED_MODELS_ENGINEERING)
		else if(istype(thing, /obj/effect/decal/cleanable))
			add_need(AI_API_NEED_JANITOR, "[strip_html_simple(thing.name, AI_API_ROUNDS_MAX_TEXT)] in [station_area.name]", thing, AI_API_NEED_MODELS_JANITOR)
