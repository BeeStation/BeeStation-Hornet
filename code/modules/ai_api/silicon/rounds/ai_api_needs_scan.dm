/**
 * Finds the needs of the station and puts them on the board, a bounded chunk at a time.
 *
 * The sweep of the station's areas is the expensive part, so it is a job on the AI API work subsystem: each run_step()
 * does at most step_budget turfs and then hands the tick back. The job collects findings and the board replaces its
 * scanned needs with them when the job finishes (see /datum/ai_api_needs_board/proc/finish_scan).
 */
/datum/ai_api_work/needs_scan
	/// Findings so far. Each is list(kind, summary, target, models, breach place or null).
	var/list/findings = list()
	/// Cheap scans still to run, as proc names, one per step. Then the area sweep starts.
	var/list/pending_scans = list(
		"scan_crew",
		"scan_apcs",
		"scan_supermatter",
	)
	/// Areas the sweep has not started yet. Null until the area sweep starts.
	var/list/areas_left
	/// The area being swept and its turfs.
	var/area/current_area
	var/list/current_turfs
	/// Next turf of current_turfs to look at.
	var/turf_index = 1
	/// Breach tiles found in the current area, and the first of them with the floor that leaks.
	var/open_tiles = 0
	var/turf/first_hole
	var/turf/first_floor
	/// FALSE lets the job sweep turfs off the station levels. For tests, which build their rooms elsewhere.
	var/station_only = TRUE
	/// The areas to sweep, or null for the station's own. For tests.
	var/list/area_override

/datum/ai_api_work/needs_scan/New(datum/needs_owner, list/areas_to_sweep, only_station = TRUE)
	owner = needs_owner
	area_override = areas_to_sweep
	station_only = only_station

/datum/ai_api_work/needs_scan/run_step()
	var/budget = step_budget
	while(length(pending_scans) && budget > 0)
		budget -= run_cheap_scan(pending_scans[1])
		pending_scans.Cut(1, 2)
	if(length(pending_scans))
		return FALSE
	if(isnull(areas_left))
		areas_left = get_areas_to_sweep()
	while(budget > 0)
		if(!current_area && !start_next_area())
			result = findings
			return TRUE
		budget -= sweep_current_area(budget)
		if(turf_index > length(current_turfs))
			finish_area()
	return FALSE

/// Runs one of the cheap scans by name. Returns how many units of work it cost.
/datum/ai_api_work/needs_scan/proc/run_cheap_scan(scan_name)
	switch(scan_name)
		if("scan_crew")
			return scan_crew()
		if("scan_apcs")
			return scan_apcs()
		if("scan_supermatter")
			return scan_supermatter()
	return 1

/// Returns the areas to sweep: the override, or the station's own areas, leaving out solars and the outdoors.
/datum/ai_api_work/needs_scan/proc/get_areas_to_sweep()
	if(area_override)
		return area_override.Copy()
	var/list/areas = list()
	for(var/area/station_area as anything in GLOB.areas)
		if(!istype(station_area, /area/station) || istype(station_area, /area/station/solars) || station_area.outdoors)
			continue
		areas += station_area
	return areas

/// Takes the next area off the list and sets up its sweep. Returns FALSE if there is none.
/datum/ai_api_work/needs_scan/proc/start_next_area()
	if(!length(areas_left))
		return FALSE
	current_area = areas_left[length(areas_left)]
	areas_left.len--
	current_turfs = current_area.get_turfs_from_all_zlevels()
	turf_index = 1
	open_tiles = 0
	first_hole = null
	first_floor = null
	return TRUE

/// Looks at turfs of the current area from turf_index on, at most budget of them. Returns how many units of work it did.
/datum/ai_api_work/needs_scan/proc/sweep_current_area(budget)
	var/spent = 0
	while(spent < budget && turf_index <= length(current_turfs))
		var/turf/place = current_turfs[turf_index++]
		spent++
		if(QDELETED(place) || !place.z || (station_only && !is_station_level(place.z)))
			continue
		if(isspaceturf(place))
			note_possible_breach(place)
			continue
		spent += length(place.contents)
		scan_turf_contents(place, current_area)
	return spent

/// Counts the space turf if it is a leaking hole, and keeps the first one.
/datum/ai_api_work/needs_scan/proc/note_possible_breach(turf/hole)
	var/turf/floor = ai_api_find_breach_floor(hole)
	if(!floor)
		return
	open_tiles++
	first_hole ||= hole
	first_floor ||= floor

/// Ends the sweep of the current area and adds its breach finding, if it has one.
/datum/ai_api_work/needs_scan/proc/finish_area()
	if(open_tiles)
		add_finding(AI_API_NEED_ENGINEERING, describe_breach(), first_floor, AI_API_NEED_MODELS_ENGINEERING, list(first_hole.x, first_hole.y, first_hole.z))
	current_area = null
	current_turfs = null
	first_hole = null
	first_floor = null

/// Returns the breach text: where the space is, which tile the need's target is, and how many tiles leak.
/datum/ai_api_work/needs_scan/proc/describe_breach()
	var/more = open_tiles > 1 ? " (+[open_tiles - 1] more)" : ""
	return "Hull breach: space at [ai_api_turf_coordinates(first_hole)], target is the floor beside it at [ai_api_turf_coordinates(first_floor)], in [current_area.name][more]"

/// Adds a finding. The board turns it into a need when the job finishes.
/datum/ai_api_work/needs_scan/proc/add_finding(kind, summary, atom/target, list/models, list/breach_place)
	findings += list(list(kind, summary, target, models, breach_place))

/// Adds findings for hurt crew and for people to drag to Medbay: the critical and the dead outside it. Returns the work it cost.
/datum/ai_api_work/needs_scan/proc/scan_crew()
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
			add_finding(AI_API_NEED_MEDICAL, "[name] is [state] in [here?.name]", person, AI_API_NEED_MODELS_MEDICAL)
		if(!in_medbay && (person.stat != CONSCIOUS))
			add_finding(AI_API_NEED_HAULING, "Drag [name] ([person.stat == DEAD ? "dead" : "critical"]) from [here?.name] to Medbay", person, list())
	return length(GLOB.human_list)

/// Returns "dead", "critical" or "injured" for a person who needs help, or null for a person who does not.
/datum/ai_api_work/needs_scan/proc/get_person_state(mob/living/carbon/human/person)
	if(person.stat == DEAD)
		return "dead"
	if(person.stat != CONSCIOUS)
		return "critical"
	var/total_damage = person.getBruteLoss() + person.getFireLoss() + person.getToxLoss() + person.getOxyLoss()
	return total_damage >= AI_API_ROUNDS_INJURED_DAMAGE ? "injured" : null

/// Adds a finding for each APC with no cell or a nearly empty one. Returns the work it cost.
/datum/ai_api_work/needs_scan/proc/scan_apcs()
	var/list/apcs = SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/apc)
	for(var/obj/machinery/power/apc/apc as anything in apcs)
		if(!is_station_level(apc.z) || !isturf(apc.loc))
			continue
		var/problem = !apc.cell ? "has no cell" : (apc.cell.percent() < AI_API_NEEDS_APC_LOW_PERCENT ? "is nearly out of charge" : null)
		if(problem)
			add_finding(AI_API_NEED_ENGINEERING, "APC in [get_area_name(apc, TRUE)] [problem]", apc, AI_API_NEED_MODELS_ENGINEERING)
	return length(apcs)

/// Adds a finding for each supermatter checklist step that is a warning. Returns the work it cost.
/datum/ai_api_work/needs_scan/proc/scan_supermatter()
	var/list/crystals = SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/supermatter_crystal)
	for(var/obj/machinery/power/supermatter_crystal/crystal as anything in crystals)
		if(!crystal.include_in_cims || !isturf(crystal.loc) || !is_station_level(crystal.z))
			continue
		var/datum/ai_api_sm_checker/checker = new(new /datum/ai_api_sm_engine(crystal), TRUE)
		var/warnings = 0
		for(var/datum/ai_api_sm_step/step as anything in checker.run_checks())
			if(step.status == AI_API_SM_WARNING && warnings++ < AI_API_ROUNDS_MAX_LISTED)
				add_finding(AI_API_NEED_ENGINEERING, "Supermatter checklist warning in [get_area_name(crystal, TRUE)]: [step.name]", crystal, AI_API_NEED_MODELS_ENGINEERING)
	return length(crystals) * AI_API_NEEDS_SM_CHECK_COST

/// Adds a finding for each damaged window and each mess on the turf.
/datum/ai_api_work/needs_scan/proc/scan_turf_contents(turf/place, area/station_area)
	for(var/atom/thing as anything in place.contents)
		if(istype(thing, /obj/structure/window))
			if(thing.get_integrity_percentage() * 100 < AI_API_NEEDS_DAMAGED_PERCENT)
				add_finding(AI_API_NEED_ENGINEERING, "Damaged window in [station_area.name]", thing, AI_API_NEED_MODELS_ENGINEERING)
		else if(istype(thing, /obj/effect/decal/cleanable))
			add_finding(AI_API_NEED_JANITOR, "[strip_html_simple(thing.name, AI_API_ROUNDS_MAX_TEXT)] in [station_area.name]", thing, AI_API_NEED_MODELS_JANITOR)
