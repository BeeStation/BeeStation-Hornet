/// Brains that have searched, by when their next search may start.
/datum/ai_api_brain
	/// world.time before which the brain's camera_search refuses to start another.
	var/camera_search_ready_at = 0

/**
 * Searches everything the cameras show for creatures, machines and items, by kind, name, equipment and area.
 *
 * The search runs as a job of SSai_api_work, so it never costs a tick of its own. The tool answers at once with
 * "queued", and the hits arrive as an event for the brain that asked.
 */
/datum/ai_api_tool/awareness/camera_search
	name = "camera_search"
	description = "Search everything the cameras show by kind, name, equipment, area. Results come as an event. Use it first against hostile reports."
	fire_and_forget = TRUE

/datum/ai_api_tool/awareness/camera_search/build_input_schema()
	return make_schema(list(
		"kind" = choice_property("What to search; meanings in skill camera_search. Default human or mob.", AI_API_SEARCH_KINDS),
		"name" = text_property("Name contains this. \"a|b\" for either.", AI_API_SEARCH_MAX_QUERY_LENGTH),
		"equipment" = text_property("Worn or held item name contains this. \"a|b\" for either.", AI_API_SEARCH_MAX_QUERY_LENGTH),
		"area" = text_property("Only in this area, by name.", AI_API_SEARCH_MAX_QUERY_LENGTH),
		"machine_type" = choice_property("kind machine: only this sort of machine.", assoc_to_keys(AI_API_SEARCH_MACHINE_TYPES)),
	))

/datum/ai_api_tool/awareness/camera_search/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error(missing_body_text)
	var/problem = get_problem(ai)
	if(problem)
		return error(problem)
	var/list/arguments = read_arguments(input)
	if(istext(arguments))
		return error("[arguments] [AI_API_SEARCH_USAGE_TEXT]")
	if(world.time < brain.camera_search_ready_at)
		return error("You searched a moment ago. Wait [round((brain.camera_search_ready_at - world.time) / (1 SECONDS), 0.1)] seconds, then search again. The last results arrive as an event.")
	var/datum/ai_api_work/entity_search/search = new
	if(!search.setup(brain, src, ai, arguments["kind"], arguments["names"], arguments["equipment"], arguments["areas"], arguments["criteria"], arguments["machine_word"]))
		qdel(search)
		return error("That kind cannot be searched. kind must be one of: [ai_api_search_kind_help()]. [AI_API_SEARCH_USAGE_TEXT]")
	var/queued = SSai_api_work.queue_work(search)
	if(istext(queued))
		qdel(search)
		return error(queued)
	brain.camera_search_ready_at = world.time + AI_API_SEARCH_COOLDOWN
	return success("Search queued ([arguments["criteria"]]). The hits arrive as an event in a moment: carry on, and act on them when they come.")

/// Returns the checked arguments as an assoc list (kind, names, equipment, areas, criteria), or error text saying what was wrong.
/datum/ai_api_tool/awareness/camera_search/proc/read_arguments(list/input)
	var/kind_text = input?["kind"]
	var/kind = get_choice_arg(input, "kind", AI_API_SEARCH_KINDS)
	if(!isnull(kind_text) && !kind)
		return "kind must be one of: [ai_api_search_kind_help()]. Not [echo_text(kind_text)]: the world and unlisted kinds cannot be searched."
	var/name_text = get_text_arg(input, "name", AI_API_SEARCH_MAX_QUERY_LENGTH)
	var/equipment_text = get_text_arg(input, "equipment", AI_API_SEARCH_MAX_QUERY_LENGTH)
	var/area_text = get_text_arg(input, "area", AI_API_SEARCH_MAX_QUERY_LENGTH)
	if(!kind && !name_text && !equipment_text && !area_text)
		return "Nothing to search for."
	var/list/areas = list()
	if(area_text)
		areas = ai_api_find_areas(area_text)
		if(!length(areas))
			var/list/close = ai_api_close_area_names(area_text)
			return length(close) > 1 ? "area \"[echo_text(area_text)]\" matches several areas: [describe_candidates(close)]. Use one name." : "No area is called [echo_text(area_text)]. Use a name from look or area_info."
	kind ||= ai_api_search_default_kind(!!equipment_text)
	var/machine_word = get_choice_arg(input, "machine_type", assoc_to_keys(AI_API_SEARCH_MACHINE_TYPES))
	if(!isnull(input?["machine_type"]) && !machine_word)
		return "machine_type must be one of [english_list(assoc_to_keys(AI_API_SEARCH_MACHINE_TYPES))], not [echo_text(input["machine_type"])]."
	if(kind == AI_API_SEARCH_KIND_MACHINE && !machine_word && !name_text && !area_text)
		return "A machine search is big: add machine_type (door, apc, turret, camera, vent), name or area to narrow it."
	var/list/equipment = ai_api_search_terms(equipment_text)
	var/list/names = ai_api_search_terms(name_text)
	if(equipment_text && !length(equipment) || name_text && !length(names))
		return "name and equipment need letters or digits to look for."
	if(length(equipment) && !(kind in AI_API_SEARCH_EQUIPMENT_KINDS))
		return "equipment only applies to people: use kind human, mob, carbon or corpse, not [kind]."
	return list("kind" = kind, "names" = names, "equipment" = equipment, "areas" = areas, "machine_word" = (kind == AI_API_SEARCH_KIND_MACHINE ? machine_word : null), "criteria" = describe_criteria(kind, name_text, equipment_text, area_text))

/// Returns the criteria as short text for the answers, with the model's words cleaned.
/datum/ai_api_tool/awareness/camera_search/proc/describe_criteria(kind, name_text, equipment_text, area_text)
	var/list/parts = list("kind [kind]")
	if(name_text)
		parts += "name \"[ai_api_display_name(name_text)]\""
	if(equipment_text)
		parts += "equipment \"[ai_api_display_name(equipment_text)]\""
	if(area_text)
		parts += "area \"[ai_api_display_name(area_text)]\""
	return parts.Join(", ")
