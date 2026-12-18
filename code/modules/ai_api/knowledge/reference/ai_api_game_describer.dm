/**
 * Reads fields out of game types for the reference tools, using initial() and global lists the game already
 * built. Nothing is ever instantiated. Output is plain text with one fact per line, trimmed of html.
 *
 * This file holds the dispatch and shared helpers. ai_api_game_describer_atoms.dm and
 * ai_api_game_describer_datums.dm hold the per-category readers.
 */
/datum/ai_api_game_describer

/// Returns the display name of a type, or an empty string if it has none.
/datum/ai_api_game_describer/proc/get_name(category, path)
	switch(category)
		if(AI_API_GAME_CATEGORY_ITEM, AI_API_GAME_CATEGORY_MACHINE, AI_API_GAME_CATEGORY_STRUCTURE, AI_API_GAME_CATEGORY_MOB, AI_API_GAME_CATEGORY_AREA)
			var/atom/atom_type = path
			return clean_text(initial(atom_type.name), AI_API_GAME_SUMMARY_LENGTH)
		if(AI_API_GAME_CATEGORY_REAGENT)
			var/datum/reagent/reagent_type = path
			return clean_text(initial(reagent_type.name), AI_API_GAME_SUMMARY_LENGTH)
		if(AI_API_GAME_CATEGORY_REACTION)
			return get_reaction_name(path)
		if(AI_API_GAME_CATEGORY_JOB)
			var/datum/job/job_type = path
			return clean_text(initial(job_type.title), AI_API_GAME_SUMMARY_LENGTH)
		if(AI_API_GAME_CATEGORY_DESIGN)
			return get_design_name(path)
		if(AI_API_GAME_CATEGORY_RECIPE)
			return get_recipe_name(path)
		if(AI_API_GAME_CATEGORY_AI_MODULE)
			var/datum/ai_module/module_type = path
			return clean_text(initial(module_type.name), AI_API_GAME_SUMMARY_LENGTH)
	return ""

/// Returns TRUE for types that only exist to group others, such as the malf module category nodes.
/datum/ai_api_game_describer/proc/is_placeholder(category, path)
	if(category != AI_API_GAME_CATEGORY_AI_MODULE)
		return FALSE
	var/datum/ai_module/module_type = path
	var/datum/ai_module/base_type = /datum/ai_module
	return initial(module_type.name) == initial(base_type.name)

/// Returns the raw description text for a type, before cleaning.
/datum/ai_api_game_describer/proc/get_description(category, path)
	switch(category)
		if(AI_API_GAME_CATEGORY_ITEM, AI_API_GAME_CATEGORY_MACHINE, AI_API_GAME_CATEGORY_STRUCTURE, AI_API_GAME_CATEGORY_MOB)
			var/atom/atom_type = path
			return initial(atom_type.desc)
		if(AI_API_GAME_CATEGORY_REAGENT)
			var/datum/reagent/reagent_type = path
			return initial(reagent_type.description)
		if(AI_API_GAME_CATEGORY_REACTION)
			return describe_reaction_equation(path)
		if(AI_API_GAME_CATEGORY_JOB)
			var/datum/job/job_type = path
			return initial(job_type.description)
		if(AI_API_GAME_CATEGORY_AREA)
			return "Area, [is_station_area(path) ? "on the station" : "not on the station"]."
		if(AI_API_GAME_CATEGORY_DESIGN)
			return get_design_description(path)
		if(AI_API_GAME_CATEGORY_RECIPE)
			return get_recipe_description(path)
		if(AI_API_GAME_CATEGORY_AI_MODULE)
			var/datum/ai_module/module_type = path
			return "[initial(module_type.cost)] processing power. [initial(module_type.description)]"
	return ""

/// Returns the short description used in search results.
/datum/ai_api_game_describer/proc/get_summary(category, path)
	return clean_text(get_description(category, path), AI_API_GAME_SUMMARY_LENGTH)

/// Returns the full text get_game_data shows for a type.
/datum/ai_api_game_describer/proc/describe(category, path)
	var/list/lines = list("[get_name(category, path)] ([category]) [path]")
	switch(category)
		if(AI_API_GAME_CATEGORY_ITEM)
			lines += describe_item(path)
		if(AI_API_GAME_CATEGORY_MACHINE)
			lines += describe_machine(path)
		if(AI_API_GAME_CATEGORY_STRUCTURE)
			lines += describe_structure(path)
		if(AI_API_GAME_CATEGORY_MOB)
			lines += describe_mob(path)
		if(AI_API_GAME_CATEGORY_REAGENT)
			lines += describe_reagent(path)
		if(AI_API_GAME_CATEGORY_REACTION)
			lines += describe_reaction(path)
		if(AI_API_GAME_CATEGORY_JOB)
			lines += describe_job(path)
		if(AI_API_GAME_CATEGORY_AREA)
			lines += describe_area(path)
		if(AI_API_GAME_CATEGORY_DESIGN)
			lines += describe_design(path)
		if(AI_API_GAME_CATEGORY_RECIPE)
			lines += describe_recipe(path)
		if(AI_API_GAME_CATEGORY_AI_MODULE)
			lines += describe_ai_module(path)
	list_clear_nulls(lines)
	return jointext(lines, "\n")

/// Strips html and line breaks from text and cuts it to the given length. Returns an empty string for non-text.
/datum/ai_api_game_describer/proc/clean_text(text, limit)
	if(!istext(text))
		return ""
	text = GLOB.html_tags.Replace(text, "")
	text = replacetext(text, "\n", " ")
	return trim(copytext(text, 1, limit + 1))

/// Returns a "Label: value" line, or nothing if the value is empty.
/datum/ai_api_game_describer/proc/field(label, value)
	if(isnull(value) || value == "")
		return null
	return "[label]: [value]"

/// Returns the description line shared by every category.
/datum/ai_api_game_describer/proc/description_line(category, path)
	return field("Description", clean_text(get_description(category, path), AI_API_GAME_DESCRIPTION_LENGTH))

/// Joins at most AI_API_GAME_MAX_LIST_ENTRIES strings, saying how many were left out.
/datum/ai_api_game_describer/proc/join_capped(list/entries)
	var/total = length(entries)
	if(!total)
		return ""
	if(total <= AI_API_GAME_MAX_LIST_ENTRIES)
		return english_list(entries)
	return "[english_list(entries.Copy(1, AI_API_GAME_MAX_LIST_ENTRIES + 1))] and [total - AI_API_GAME_MAX_LIST_ENTRIES] more"

/// Returns "Name x amount" strings for an assoc list of types and amounts.
/datum/ai_api_game_describer/proc/format_type_amounts(list/amounts)
	var/list/formatted = list()
	for(var/entry in amounts)
		var/amount = amounts[entry]
		var/entry_name = get_any_type_name(entry)
		formatted += isnum(amount) ? "[entry_name] x[amount]" : entry_name
	return formatted

/// Returns the name of a reagent, material, atom or datum type, or the text itself if it is not a type.
/datum/ai_api_game_describer/proc/get_any_type_name(entry)
	if(!ispath(entry))
		return "[entry]"
	var/entry_name
	if(ispath(entry, /atom))
		var/atom/atom_type = entry
		entry_name = initial(atom_type.name)
	else if(ispath(entry, /datum/reagent))
		var/datum/reagent/reagent_type = entry
		entry_name = initial(reagent_type.name)
	else if(ispath(entry, /datum/material))
		var/datum/material/material_type = entry
		entry_name = initial(material_type.name)
	return clean_text(entry_name, AI_API_GAME_SUMMARY_LENGTH) || "[entry]"
