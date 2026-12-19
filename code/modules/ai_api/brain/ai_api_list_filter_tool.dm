// What the listing tools share to work with large_search: a lifted result cap and the hint that points to it.

/// TRUE while large_search runs this tool to collect every entry instead of the usual few.
/datum/ai_api_tool/var/uncapped = FALSE

/// Returns how many entries this tool may list: its usual cap, or the large search cap while uncapped.
/datum/ai_api_tool/proc/result_cap(normal_cap)
	return uncapped ? AI_API_FILTER_MAX_CANDIDATES : normal_cap

/**
 * Adds the line that points to large_search to a result, unless large_search is collecting this result itself.
 * hidden is how many entries were cut, or 0 when nothing was cut but the list is long.
 */
/datum/ai_api_tool/proc/add_large_search_hint(list/lines, source, hidden = 0)
	if(uncapped)
		return
	var/cut_text = hidden > 0 ? "[hidden] more not shown. " : "Long list. "
	lines += "[cut_text]For a big search use large_search source=[source] goal=<what you want>."
