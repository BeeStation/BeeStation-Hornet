/**
 * Out-of-character reference tools. They let the model learn how the game works by reading type data:
 * search_game_data finds typepaths, get_game_data reads one, list_subtypes browses the hierarchy.
 * All three only look things up in GLOB.ai_api_game_index and never turn text into a type.
 */
/datum/ai_api_tool/game_reference
/// Returns the model's optional limit argument clamped to 1..max_limit, or default_limit if it gave none.
/datum/ai_api_tool/game_reference/proc/get_limit_arg(list/input, default_limit, max_limit)
	var/value = input?["limit"]
	if(!isnum(value) || isnan(value) || isinf(value))
		return default_limit
	return clamp(round(value), 1, max_limit)

/// Returns one result line: name | typepath | category | short description.
/datum/ai_api_tool/game_reference/proc/format_entry(category, path)
	var/datum/ai_api_game_describer/describer = GLOB.ai_api_game_index.describer
	return "[describer.get_name(category, path)] | [path] | [category] | [describer.get_summary(category, path)]"

/datum/ai_api_tool/game_reference/search_game_data
	name = "search_game_data"
	description = "Out-of-character reference. Search the game's items, machines, structures, mobs, reagents, chemical reactions, jobs, areas, \
		research designs, crafting recipes and malf modules by name or typepath. Returns name | typepath | category | short description. \
		Use get_game_data with a returned typepath for details."

/datum/ai_api_tool/game_reference/search_game_data/build_input_schema()
	return make_schema(list(
		"query" = text_property("Part of a name or typepath, at least [AI_API_GAME_MIN_QUERY_LENGTH] characters, such as 'crowbar' or 'plasma'.", AI_API_GAME_MAX_QUERY_LENGTH),
		"category" = choice_property("Only search this category. Omit to search all.", AI_API_GAME_CATEGORIES),
		"limit" = number_property("Most results to return, default [AI_API_GAME_DEFAULT_SEARCH_LIMIT], at most [AI_API_GAME_MAX_SEARCH_LIMIT].", 1, AI_API_GAME_MAX_SEARCH_LIMIT),
	), list("query"))

/datum/ai_api_tool/game_reference/search_game_data/execute(datum/ai_api_brain/brain, list/input)
	var/query = get_text_arg(input, "query", AI_API_GAME_MAX_QUERY_LENGTH)
	if(!query || length(query) < AI_API_GAME_MIN_QUERY_LENGTH)
		return error("query is missing, not text, shorter than [AI_API_GAME_MIN_QUERY_LENGTH] characters or longer than [AI_API_GAME_MAX_QUERY_LENGTH]. Give a word such as 'crowbar' or 'plasma'.")
	var/category = get_choice_arg(input, "category", AI_API_GAME_CATEGORIES)
	if(!isnull(input?["category"]) && !category)
		return error("category [echo_text(input["category"])] is not valid. Use one of: [english_list(AI_API_GAME_CATEGORIES)], or leave category out to search everything.")
	var/limit = get_limit_arg(input, AI_API_GAME_DEFAULT_SEARCH_LIMIT, AI_API_GAME_MAX_SEARCH_LIMIT)
	var/list/matches = GLOB.ai_api_game_index.search(query, category, limit)
	if(!length(matches))
		return success("No matches for [echo_text(query)]. Try a shorter or different word, or search without a category.")
	var/list/lines = list()
	for(var/list/match as anything in matches)
		lines += format_entry(match[1], match[2])
	return success(jointext(lines, "\n"))

/datum/ai_api_tool/game_reference/get_game_data
	name = "get_game_data"
	description = "Out-of-character reference. Read the stats and description of one type, such as an item's damage and size, a machine's access \
		requirements, a reagent's effects and reactions, a job's access, or a design's materials. Takes a typepath from search_game_data."

/datum/ai_api_tool/game_reference/get_game_data/build_input_schema()
	return make_schema(list(
		"typepath" = text_property("A typepath exactly as returned by search_game_data, such as /obj/item/crowbar.", AI_API_GAME_MAX_QUERY_LENGTH),
	), list("typepath"))

/datum/ai_api_tool/game_reference/get_game_data/execute(datum/ai_api_brain/brain, list/input)
	var/path_text = get_text_arg(input, "typepath", AI_API_GAME_MAX_QUERY_LENGTH)
	if(!path_text)
		return error("typepath is missing, empty or not text. Call search_game_data first, then pass a typepath from its results.")
	var/path = GLOB.ai_api_game_index.find_entry(path_text)
	if(!path)
		return error("[echo_text(path_text)] is not a typepath in the game data. Call search_game_data first and pass a typepath exactly as it returns it.")
	var/category = GLOB.ai_api_game_index.get_category_of(path)
	return success(GLOB.ai_api_game_index.describer.describe(category, path))

/datum/ai_api_tool/game_reference/list_subtypes
	name = "list_subtypes"
	description = "Out-of-character reference. List the direct subtypes of a typepath to browse the game's type hierarchy, for example the \
		kinds of crowbar or the types under /obj/item/clothing. Takes a typepath from search_game_data or a category root such as /obj/item."

/datum/ai_api_tool/game_reference/list_subtypes/build_input_schema()
	return make_schema(list(
		"typepath" = text_property("A typepath from search_game_data, or a root such as /obj/item or /datum/reagent.", AI_API_GAME_MAX_QUERY_LENGTH),
		"limit" = number_property("Most results to return, default [AI_API_GAME_DEFAULT_SUBTYPE_LIMIT], at most [AI_API_GAME_MAX_SUBTYPE_LIMIT].", 1, AI_API_GAME_MAX_SUBTYPE_LIMIT),
	), list("typepath"))

/datum/ai_api_tool/game_reference/list_subtypes/execute(datum/ai_api_brain/brain, list/input)
	var/path_text = get_text_arg(input, "typepath", AI_API_GAME_MAX_QUERY_LENGTH)
	var/category = path_text && GLOB.ai_api_game_index.get_category_for_text(path_text)
	if(!category)
		return error("[echo_text(input?["typepath"])] is not a typepath in the game data. Call search_game_data first and pass a typepath exactly as it returns it, or use a root such as /obj/item.")
	var/list/category_entries = GLOB.ai_api_game_index.get_entries(category)
	if(!category_entries[path_text] && path_text != "[GLOB.ai_api_game_index.get_root_type(category)]")
		return error("[echo_text(path_text)] is not a typepath in the game data. Call search_game_data first and pass a typepath exactly as it returns it.")
	var/limit = get_limit_arg(input, AI_API_GAME_DEFAULT_SUBTYPE_LIMIT, AI_API_GAME_MAX_SUBTYPE_LIMIT)
	var/list/children = GLOB.ai_api_game_index.get_children(category, path_text)
	if(!length(children))
		return success("[path_text] has no subtypes in the [category] category.")
	var/list/lines = list()
	for(var/i in 1 to min(limit, length(children)))
		var/list/child = children[i]
		lines += format_entry(child[1], child[2])
	if(length(children) > limit)
		lines += "...and [length(children) - limit] more. Raise limit or search by name."
	return success(jointext(lines, "\n"))
