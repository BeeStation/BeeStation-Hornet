/**
 * A big search: collects every entry of a listing (up to AI_API_FILTER_MAX_CANDIDATES), has a cheap model pick the ones
 * that fit the goal, and returns those lines unchanged. Slower and not free, so it is for long lists.
 *
 * The entries come from the normal listing tools, run with their cap lifted, so there is one source of truth for each.
 * If the filter fails the normal, capped listing is returned with the reason.
 */
/datum/ai_api_tool/large_search
	name = "large_search"
	description = "Cheap model picks the best entries of a long list for your goal. Small cost, takes seconds."
	/// Source name to the name of the listing tool that supplies it.
	var/list/sources = list(
		"view" = "search_view",
		"cameras" = "camera_list",
		"crew" = "crew_monitor",
		"interfaces" = "list_interfaces",
	)

/datum/ai_api_tool/large_search/build_input_schema()
	return make_schema(list(
		"goal" = text_property("What you want, e.g. power for the satellite.", AI_API_FILTER_GOAL_MAX_LENGTH),
		"source" = choice_property("Where to search.", assoc_to_keys(sources)),
		"near" = text_property("view only: search around this \"x,y\" or area name.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"range" = number_property("view only: tiles to search.", 1, AI_API_AWARE_SEARCH_MAX_RANGE),
	), list("goal", "source"))

/datum/ai_api_tool/large_search/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/goal = get_text_arg(input, "goal", AI_API_FILTER_GOAL_MAX_LENGTH)
	if(!goal)
		return error("[describe_text_arg_problem(input, "goal", AI_API_FILTER_GOAL_MAX_LENGTH)] Say what you want in a few words.")
	var/source = get_choice_arg(input, "source", assoc_to_keys(sources))
	if(!source)
		return error("source must be one of: [english_list(assoc_to_keys(sources))].")
	var/datum/ai_api_tool/listing = get_listing_tool(brain, source)
	if(!listing)
		return error("The [source] source is not available to you.")
	var/datum/ai_api_tool_result/everything = collect(brain, source, listing, input)
	if(everything.is_error)
		return everything
	var/list/lines = splittext(everything.text, "\n")
	var/datum/ai_api_list_filter/filter = new(brain.source_name)
	var/list/chosen = filter.pick_lines(goal, lines)
	if(filter.failure_reason)
		return success("[filter.note]\n[get_fallback_text(brain, source, listing, input, everything)]")
	return success("[filter.note ? "[filter.note]\n" : ""][chosen.Join("\n")]")

/// Returns the listing tool of a source in this brain, or null.
/datum/ai_api_tool/large_search/proc/get_listing_tool(datum/ai_api_brain/brain, source)
	return brain.tools_by_name[sources[source]]

/// Returns the listing tool's input for a source, copying only the arguments that source takes.
/datum/ai_api_tool/large_search/proc/build_listing_input(source, list/input)
	var/list/listing_input = list()
	if(source == "view")
		listing_input["near"] = input["near"]
		listing_input["range"] = input["range"]
	return listing_input

/// Returns the result holding every entry, one per line.
/datum/ai_api_tool/large_search/proc/collect(datum/ai_api_brain/brain, source, datum/ai_api_tool/listing, list/input)
	listing.uncapped = TRUE
	var/datum/ai_api_tool_result/result
	try
		result = listing.execute(brain, build_listing_input(source, input))
	catch(var/exception/caught)
		listing.uncapped = FALSE
		throw caught
	listing.uncapped = FALSE
	return result || error("The listing returned nothing.")

/// Returns the text shown when the filter failed: the usual capped listing.
/datum/ai_api_tool/large_search/proc/get_fallback_text(datum/ai_api_brain/brain, source, datum/ai_api_tool/listing, list/input, datum/ai_api_tool_result/everything)
	var/datum/ai_api_tool_result/usual = listing.execute(brain, build_listing_input(source, input))
	return usual ? usual.text : everything.text

/// The cyborg's sources: its own search and area list.
/datum/ai_api_tool/large_search/cyborg
	sources = list(
		"view" = "cyborg_search",
		"areas" = "cyborg_list_areas",
	)
