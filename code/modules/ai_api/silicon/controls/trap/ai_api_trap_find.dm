// What set_trap looks up from the model's text: the person, the room, the turret panels and the doors. The text is untrusted:
// it is only compared with names and handles the game holds, never turned into a type or a reference.

/// Returns the person the query names, or error text. A #handle, then the visible name, then the real name of crew on the manifest.
/datum/ai_api_tool/awareness/control/set_trap/proc/find_target(datum/ai_api_brain/silicon/brain, mob/living/silicon/ai/ai, query)
	var/found = lookup_handle(ai, query)
	if(!isnull(found))
		if(istext(found))
			return found
		if(isliving(found) && found != ai)
			return found
		return "[echo_text(query)] is not a person. Give a person's name or the #handle of one."
	var/list/by_visible_name = list()
	var/list/by_real_name = list()
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(candidate == ai || !(ishuman(candidate) || issilicon(candidate)))
			continue
		LAZYADD(by_visible_name[candidate.name], candidate)
		if(ishuman(candidate) && GLOB.manifest && find_record(candidate.real_name, GLOB.manifest.general)) // A masked crew member is still known from the manifest.
			LAZYADD(by_real_name[candidate.real_name], candidate)
	var/list/hits = ai_api_match_names(assoc_to_keys(by_visible_name), query)
	var/list/people = by_visible_name
	if(!length(hits))
		hits = ai_api_match_names(assoc_to_keys(by_real_name), query)
		people = by_real_name
	if(!length(hits))
		return "Nobody is called [echo_text(query)]. Give the full name as the manifest or look shows it, or a #handle."
	if(length(hits) > 1)
		return "[echo_text(query)] matches several people: [describe_names(brain, hits)]. Use the full name or a #handle."
	var/list/named = people[hits[1]]
	if(length(named) > 1)
		return "Several people are called [echo_text(query)]. Use the #handle of the one you mean."
	return named[1]

/// Returns the names as text for an error, escaped and capped.
/datum/ai_api_tool/awareness/control/set_trap/proc/describe_names(datum/ai_api_brain/silicon/brain, list/names)
	var/list/shown = list()
	for(var/name as anything in names)
		if(length(shown) >= AI_API_CONTROL_MAX_UNSEEN_LISTED)
			break
		shown += brain.escape_untrusted_text(name, AI_API_TRAP_MAX_NAME_LENGTH)
	var/more = length(names) - length(shown)
	return "[english_list(shown)][more > 0 ? " and [more] more" : ""]"

/// Returns the areas the query names (all that share the chosen name), or error text.
/datum/ai_api_tool/awareness/control/set_trap/proc/find_rooms(datum/ai_api_brain/silicon/brain, query)
	var/list/rooms = ai_api_find_areas(query)
	if(length(rooms))
		return rooms
	var/list/close = ai_api_close_area_names(query)
	if(length(close) > 1)
		return "[echo_text(query)] matches several areas: [describe_names(brain, close)]. Use the exact area name."
	return "No area is called [echo_text(query)]. Use an area name as area_info shows it."

/// Returns the turret control panels of the room's turrets, or error text. Panels the AI cannot use are left out, with why in unusable.
/datum/ai_api_tool/awareness/control/set_trap/proc/find_panels(mob/living/silicon/ai/ai, list/areas, area_name, list/unusable)
	var/turret_count = 0
	var/list/panels = list()
	for(var/obj/machinery/porta_turret/turret as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/porta_turret))
		if(QDELETED(turret) || !(get_area(turret) in areas))
			continue
		turret_count++
		if(turret.control_panel)
			panels |= turret.control_panel
	if(!turret_count)
		return "There are no turrets in [area_name], so a trap there has nothing to fire. Pick a room with turrets."
	if(!length(panels))
		return "The [turret_count] turret[turret_count == 1 ? "" : "s"] in [area_name] have no control panel linked, so you cannot switch them."
	var/datum/ai_api_tool/awareness/control/turret_control/helper = ai_api_trap_turret_helper()
	var/list/usable = list()
	for(var/obj/machinery/turretid/panel as anything in panels)
		var/problem = helper.get_panel_problem(ai, panel)
		if(problem)
			unusable += problem
		else
			usable += panel
	if(!length(usable))
		return "You cannot control the turrets in [area_name]: [unusable[1]]"
	return usable

/// Returns the airlocks to bolt, or error text. The doors the model lists by #handle, else the airlocks on or next to the room. skipped counts the default doors left out as unbolt-able.
/datum/ai_api_tool/awareness/control/set_trap/proc/find_doors(mob/living/silicon/ai/ai, list/input, list/areas, area_name, list/skipped)
	var/given = input["doors"]
	if(!isnull(given))
		return find_listed_doors(ai, given)
	var/list/found = list()
	for(var/obj/machinery/door/airlock/door as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/door/airlock))
		if(isturf(door.loc) && borders_rooms(door, areas))
			found += door
	if(!length(found))
		return "[area_name] has no airlocks to bolt. Give doors, a list of airlock #handles from look."
	if(length(found) > AI_API_TRAP_MAX_DOORS)
		return "[length(found)] airlocks border [area_name], more than the [AI_API_TRAP_MAX_DOORS] a trap bolts. Give doors, a list of the airlock #handles to bolt."
	var/list/boltable = list()
	for(var/obj/machinery/door/airlock/door as anything in found)
		if(ai_api_trap_bolt_problem(ai, door))
			skipped += door
		else
			boltable += door
	if(!length(boltable))
		return "None of the airlocks around [area_name] can be bolted by you: [ai_api_trap_bolt_problem(ai, found[1])]"
	return boltable

/// Returns the airlocks the #handles name, or error text. Each must be bolt-able now.
/datum/ai_api_tool/awareness/control/set_trap/proc/find_listed_doors(mob/living/silicon/ai/ai, given)
	if(!islist(given) || !length(given) || length(given) > AI_API_TRAP_MAX_DOORS)
		return "doors must be a list of 1 to [AI_API_TRAP_MAX_DOORS] airlock #handles from look. Leave it out to bolt the room's own airlocks."
	var/list/chosen = list()
	for(var/entry in given)
		var/found = istext(entry) && length(entry) <= AI_API_TRAP_MAX_QUERY_LENGTH ? lookup_handle(ai, entry) : null
		if(isnull(found))
			return "doors entry [echo_text(entry)] is not an airlock #handle. List handles as look shows them."
		if(istext(found))
			return found
		if(!istype(found, /obj/machinery/door/airlock))
			return "[echo_text(entry)] is not an airlock, so it cannot be bolted. List airlock #handles."
		var/problem = ai_api_trap_bolt_problem(ai, found)
		if(problem)
			return problem
		chosen |= found
	return chosen

/// Returns TRUE if the door stands in one of the areas or next to a tile of one, so it is a way in or out of the room.
/datum/ai_api_tool/awareness/control/set_trap/proc/borders_rooms(obj/machinery/door/airlock/door, list/areas)
	if(get_area(door) in areas)
		return TRUE
	for(var/direction in GLOB.cardinals)
		var/turf/neighbour = get_step(door, direction)
		if(neighbour && (get_area(neighbour) in areas))
			return TRUE
	return FALSE
