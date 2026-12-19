/**
 * Searches one area for items of a kind, by name, in the open or inside closed unlocked containers.
 *
 * The AI searches only what its cameras show. The cyborg searches the area it is in or one close to it. The search runs
 * as a job of SSai_api_work: the tool answers at once with "queued", and the hits arrive as an event.
 */
/datum/ai_api_tool/awareness/area_search
	name = "area_search"
	description = "Search a camera-covered area for items by kind (gas_tank, canister, tool, weapon...) and name, also in closed lockers. Hits come as an event."
	fire_and_forget = TRUE
	/// TRUE if the searcher can only search turfs the camera net shows.
	var/camera_needed = TRUE

/datum/ai_api_tool/awareness/area_search/build_input_schema()
	return make_schema(list(
		"kind" = choice_property("What to find. Meanings in skill camera_search.", AI_API_AREA_SEARCH_KINDS),
		"area" = text_property("Area name, from area_info or camera_list.", AI_API_AREA_SEARCH_MAX_QUERY_LENGTH),
		"name" = text_property("Name contains this, any case. \"a|b\" for either.", AI_API_AREA_SEARCH_MAX_QUERY_LENGTH),
		"containers" = list("type" = "boolean", "description" = "Also look in closed, unlocked lockers, crates and bags. Default false."),
	), list("kind", "area"))

/datum/ai_api_tool/awareness/area_search/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/problem = get_problem(viewer)
	if(problem)
		return error(problem)
	var/list/arguments = read_arguments(viewer, input)
	if(istext(arguments))
		return error("[arguments] [AI_API_AREA_SEARCH_USAGE_TEXT]")
	var/datum/ai_api_work/area_search/search = new
	if(!search.setup(brain, src, viewer, arguments["kind"], arguments["names"], arguments["containers"], arguments["turfs"], arguments["criteria"], camera_needed))
		qdel(search)
		return error("kind must be one of: [english_list(AI_API_AREA_SEARCH_KINDS)]. [AI_API_AREA_SEARCH_USAGE_TEXT]")
	var/queued = SSai_api_work.queue_work(search)
	if(istext(queued))
		qdel(search)
		return error(queued)
	return success("Search queued ([arguments["criteria"]]). The hits arrive as an event in a moment: carry on, and act on them when they come.")

/// Returns the checked arguments as an assoc list (kind, names, containers, turfs, criteria), or error text saying what was wrong.
/datum/ai_api_tool/awareness/area_search/proc/read_arguments(mob/living/silicon/viewer, list/input)
	var/kind = get_choice_arg(input, "kind", AI_API_AREA_SEARCH_KINDS)
	if(!kind)
		return "kind must be one of: [english_list(AI_API_AREA_SEARCH_KINDS)], not [echo_text(input?["kind"])]."
	var/containers = get_bool_arg(input, "containers", FALSE)
	if(isnull(containers))
		return describe_bool_arg_problem(input, "containers")
	var/name_text = get_text_arg(input, "name", AI_API_AREA_SEARCH_MAX_QUERY_LENGTH)
	var/list/names = ai_api_search_terms(name_text)
	if(!isnull(input?["name"]) && !length(names))
		return "name needs letters or digits to look for, at most [AI_API_AREA_SEARCH_MAX_QUERY_LENGTH] characters."
	var/list/areas = find_areas(viewer, input)
	if(istext(areas))
		return areas
	var/turf/origin = get_turf(viewer.ai_api_view_origin())
	var/list/turfs = list()
	for(var/area/each as anything in areas)
		turfs += each.get_turfs_by_zlevel(origin.z)
	if(!length(turfs))
		return "[describe_areas(areas)] has no tiles on your level."
	if(length(turfs) > AI_API_AREA_SEARCH_MAX_TURFS)
		return "[describe_areas(areas)] is too big to search ([length(turfs)] tiles, the limit is [AI_API_AREA_SEARCH_MAX_TURFS]). Search a room in it instead."
	return list("kind" = kind, "names" = names, "containers" = containers, "turfs" = turfs, "criteria" = describe_criteria(kind, name_text, containers, areas))

/// Returns the areas to search (the areas of one name), or error text. The AI must name one; a cyborg may leave it out for its own area.
/datum/ai_api_tool/awareness/area_search/proc/find_areas(mob/living/silicon/viewer, list/input)
	var/area_text = get_text_arg(input, "area", AI_API_AREA_SEARCH_MAX_QUERY_LENGTH)
	if(!area_text)
		return "area is missing: give an area name from area_info or camera_list."
	var/list/areas = ai_api_find_areas(area_text)
	if(length(areas))
		return areas
	var/list/close = ai_api_close_area_names(area_text)
	if(length(close) > 1)
		return "area [echo_text(area_text)] matches several areas: [describe_candidates(close)]. Use one name."
	return "No area is called [echo_text(area_text)]. Use a name from area_info or camera_list."

/// Returns the areas' name as text for an answer.
/datum/ai_api_tool/awareness/area_search/proc/describe_areas(list/areas)
	var/area/first = areas[1]
	return "[ai_api_display_name(first.name)]"

/// Returns the criteria as short text for the answers, with the model's words cleaned.
/datum/ai_api_tool/awareness/area_search/proc/describe_criteria(kind, name_text, containers, list/areas)
	var/list/parts = list("kind [kind]", "area \"[describe_areas(areas)]\"")
	if(name_text)
		parts += "name \"[ai_api_display_name(name_text)]\""
	if(containers)
		parts += "with containers"
	return parts.Join(", ")

/// Returns one line for a hit: handle, name, place, the container it is in, and a tank's or canister's pressure.
/datum/ai_api_tool/awareness/area_search/proc/describe_hit(mob/living/silicon/viewer, obj/thing, obj/holder)
	var/pressure = ai_api_area_search_pressure_text(thing)
	return "[handle_tag(viewer, thing)] [ai_api_display_name(thing.name)] | [ai_api_coord_text(thing)][holder ? " | in [ai_api_display_name(holder.name)] [handle_tag(viewer, holder)]" : ""][pressure ? " | [pressure]" : ""]"

/// The cyborg's area_search: its own area, or one near it, with no camera needed.
/datum/ai_api_tool/awareness/area_search/cyborg
	description = "Search your area or one near you for items by kind (gas_tank, canister, tool...) and name, also in closed lockers. Hits come as an event."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	camera_needed = FALSE

/datum/ai_api_tool/awareness/area_search/cyborg/build_input_schema()
	return make_schema(list(
		"kind" = choice_property("What to find: gas_tank, canister, tool, weapon, medical, any...", AI_API_AREA_SEARCH_KINDS),
		"area" = text_property("Area name, yours or within [AI_API_AREA_SEARCH_BORG_RANGE] tiles. Default: your own.", AI_API_AREA_SEARCH_MAX_QUERY_LENGTH),
		"name" = text_property("Name contains this, any case. \"a|b\" for either.", AI_API_AREA_SEARCH_MAX_QUERY_LENGTH),
		"containers" = list("type" = "boolean", "description" = "Also look in closed, unlocked lockers, crates and bags. Default false."),
	), list("kind"))

/datum/ai_api_tool/awareness/area_search/cyborg/find_areas(mob/living/silicon/viewer, list/input)
	var/area_text = get_text_arg(input, "area", AI_API_AREA_SEARCH_MAX_QUERY_LENGTH)
	if(!area_text)
		return list(get_area(viewer))
	var/list/areas = ..()
	if(istext(areas))
		return areas
	var/list/reachable = get_reachable_areas(viewer)
	for(var/area/each as anything in areas)
		if(each in reachable)
			return list(each)
	return "[describe_areas(areas)] is more than [AI_API_AREA_SEARCH_BORG_RANGE] tiles from you. Go there with cyborg_move_to, or ask your AI: ask_ai with search."

/// Returns the areas that have a turf within AI_API_AREA_SEARCH_BORG_RANGE tiles of the cyborg.
/datum/ai_api_tool/awareness/area_search/cyborg/proc/get_reachable_areas(mob/living/silicon/viewer)
	var/list/reachable = list()
	for(var/turf/spot in range(AI_API_AREA_SEARCH_BORG_RANGE, get_turf(viewer)))
		reachable |= spot.loc
	return reachable
