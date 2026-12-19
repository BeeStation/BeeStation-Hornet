/**
 * Lists the areas of the cyborg's level with the coordinates of the open tile in the middle of each and the distance,
 * nearest first, a page at a time. The coordinates work as destinations of cyborg_move_to, cyborg_route and cyborg_drag_to.
 */
/datum/ai_api_tool/borg_action/list_areas
	name = "cyborg_list_areas"
	description = "List areas of your level nearest first, with centre coordinates and distance; either works as a destination. Optional name filter and page."

/datum/ai_api_tool/borg_action/list_areas/build_input_schema()
	return make_schema(list(
		"filter" = text_property("Partial name filter.", AI_API_BORG_MAX_QUERY_LENGTH),
		"page" = number_property("Page, from 1.", 1, 1000),
	))

/datum/ai_api_tool/borg_action/list_areas/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_charged_borg(brain)
	if(!istype(borg))
		return borg
	var/filter = get_text_arg(input, "filter", AI_API_BORG_MAX_QUERY_LENGTH)
	var/raw_filter = input?["filter"]
	if(!filter && !isnull(raw_filter) && (!istext(raw_filter) || length(trim(raw_filter))))
		return error("[describe_text_arg_problem(input, "filter", AI_API_BORG_MAX_QUERY_LENGTH)] Usage: cyborg_list_areas with an optional text filter such as \"med\" and an optional page number.")
	var/page = 1
	if(!isnull(input?["page"]))
		page = get_number_arg(input, "page", 1, 1000)
		if(!page)
			return error("[describe_number_arg_problem(input, "page", 1, 1000)] Usage: cyborg_list_areas with an optional text filter and an optional page number starting at 1.")
		page = round(page)
	var/list/entries = ai_api_cyborg_area_entries(borg)
	if(filter)
		entries = ai_api_cyborg_filter_areas(entries, filter)
	if(!length(entries))
		return success(describe_empty(borg, filter))
	return success(describe_page(entries, round(page), filter))

/// Returns the text for a filter that matched no area (or a level with none).
/datum/ai_api_tool/borg_action/list_areas/proc/describe_empty(mob/living/silicon/robot/borg, filter)
	if(!filter)
		return "No areas with floor on your level."
	var/list/closest = ai_api_cyborg_closest_areas(ai_api_cyborg_area_entries(borg), filter, AI_API_BORG_MAX_SUGGESTED_AREAS)
	return "No area matches \"[strip_html_simple(filter, AI_API_BORG_MAX_QUERY_LENGTH)]\". Nearest areas: [ai_api_cyborg_describe_area_entries(closest)]. Try a shorter filter."

/// Returns one page of the entries as lines of "Name (x,y), N tiles", with the page position.
/datum/ai_api_tool/borg_action/list_areas/proc/describe_page(list/entries, page, filter)
	var/page_size = result_cap(AI_API_BORG_AREA_PAGE_SIZE)
	var/pages = CEILING(length(entries) / page_size, 1)
	page = min(page, pages)
	var/first = (page - 1) * page_size + 1
	var/last = min(first + page_size - 1, length(entries))
	var/list/lines = list("[length(entries)] area\s[filter ? " matching \"[strip_html_simple(filter, AI_API_BORG_MAX_QUERY_LENGTH)]\"" : ""] on your level, nearest first, page [page] of [pages]. Use a name or the (x,y) as a destination.")
	for(var/i in first to last)
		var/datum/ai_api_cyborg_area_entry/entry = entries[i]
		lines += "[entry.describe()], [entry.distance] tiles"
	if(page < pages)
		lines += "More: call again with page [page + 1]."
		add_large_search_hint(lines, "areas", length(entries) - last)
	return lines.Join("\n")
