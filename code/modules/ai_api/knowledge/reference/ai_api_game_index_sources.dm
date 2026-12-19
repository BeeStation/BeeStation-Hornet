// Where each category's types come from, and the hierarchy browsing built on top of the index.

/// Returns the type every entry of the category descends from.
/datum/ai_api_game_index/proc/get_root_type(category)
	switch(category)
		if(AI_API_GAME_CATEGORY_ITEM)
			return /obj/item
		if(AI_API_GAME_CATEGORY_MACHINE)
			return /obj/machinery
		if(AI_API_GAME_CATEGORY_STRUCTURE)
			return /obj/structure
		if(AI_API_GAME_CATEGORY_MOB)
			return /mob/living
		if(AI_API_GAME_CATEGORY_REAGENT)
			return /datum/reagent
		if(AI_API_GAME_CATEGORY_REACTION)
			return /datum/chemical_reaction
		if(AI_API_GAME_CATEGORY_JOB)
			return /datum/job
		if(AI_API_GAME_CATEGORY_AREA)
			return /area
		if(AI_API_GAME_CATEGORY_DESIGN)
			return /datum/design
		if(AI_API_GAME_CATEGORY_RECIPE)
			return /datum/crafting_recipe
		if(AI_API_GAME_CATEGORY_AI_MODULE)
			return /datum/ai_module
	return null

/// Returns every candidate type for the category, before filtering. Prefers lists the game already built over typesof().
/datum/ai_api_game_index/proc/get_source_types(category)
	switch(category)
		if(AI_API_GAME_CATEGORY_REACTION)
			if(!GLOB.chemical_reactions_list)
				build_chemical_reactions_list()
			return assoc_to_keys(GLOB.chemical_reactions_list)
		if(AI_API_GAME_CATEGORY_JOB)
			return get_job_types()
		if(AI_API_GAME_CATEGORY_RECIPE)
			return get_recipe_types()
		if(AI_API_GAME_CATEGORY_AI_MODULE)
			return GLOB.malf_modules.Copy()
	return subtypesof(get_root_type(category))

/// Returns the types of the jobs the job subsystem created, or all job subtypes before it has.
/datum/ai_api_game_index/proc/get_job_types()
	var/list/job_types = list()
	for(var/datum/job/job as anything in SSjob.all_occupations)
		job_types += job.type
	if(!length(job_types))
		return subtypesof(/datum/job)
	return job_types

/// Returns the types of the crafting recipes the game registered, or all recipe subtypes before it has.
/datum/ai_api_game_index/proc/get_recipe_types()
	var/list/recipe_types = list()
	for(var/datum/crafting_recipe/recipe as anything in GLOB.crafting_recipes)
		recipe_types |= recipe.type
	if(!length(recipe_types))
		return subtypesof(/datum/crafting_recipe)
	return recipe_types

/**
 * Returns the entries whose nearest indexed ancestor is the given type, as a list of list(category, path).
 * Pass the category root to start at the top. Abstract types are not indexed, so their children appear under
 * the nearest ancestor that is.
 */
/datum/ai_api_game_index/proc/get_children(category, parent_text)
	var/list/category_entries = get_entries(category)
	var/list/children = list()
	for(var/path_text in category_entries)
		if(get_indexed_parent_text(category_entries, path_text, "[get_root_type(category)]") == parent_text)
			children += list(list(category, category_entries[path_text]))
	return children

/// Walks up a path text one segment at a time and returns the first ancestor that is indexed, or the root text.
/datum/ai_api_game_index/proc/get_indexed_parent_text(list/category_entries, path_text, root_text)
	var/ancestor_text = path_text
	while(TRUE)
		var/last_slash = find_last_slash(ancestor_text)
		if(!last_slash)
			return root_text
		ancestor_text = copytext(ancestor_text, 1, last_slash)
		if(ancestor_text == root_text || category_entries[ancestor_text])
			return ancestor_text

/// Returns the position of the last "/" in the text, or 0 if there is none.
/datum/ai_api_game_index/proc/find_last_slash(text)
	var/position = 0
	var/next = findtext(text, "/")
	while(next)
		position = next
		next = findtext(text, "/", next + 1)
	return position
