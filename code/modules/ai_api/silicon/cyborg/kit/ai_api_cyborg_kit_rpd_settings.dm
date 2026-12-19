/**
 * Reads and changes the settings of a rapid pipe dispenser through the same vars its interface sets (ui_act), without the interface.
 *
 * Every name is looked up in the RPD's own recipe lists, so nothing from the model is ever turned into a type path.
 */

/// Returns an assoc list of unique label to recipe for the RPD category number. A name used in two groups is shown with its group in front.
/proc/ai_api_rpd_get_recipes(category)
	var/list/groups
	switch(category)
		if(AI_API_RPD_CATEGORY_DISPOSAL)
			groups = GLOB.disposal_pipe_recipes
		if(AI_API_RPD_CATEGORY_TRANSIT)
			groups = GLOB.transit_tube_recipes
		else
			groups = GLOB.atmos_pipe_recipes
	var/list/labelled = list()
	for(var/group in groups)
		for(var/datum/pipe_info/recipe as anything in groups[group])
			labelled[labelled[recipe.name] ? "[group] [recipe.name]" : recipe.name] = recipe
	return labelled

/// Returns the group name of the recipe, like "Devices".
/proc/ai_api_rpd_get_group(datum/pipe_info/recipe)
	for(var/list/groups in list(GLOB.atmos_pipe_recipes, GLOB.disposal_pipe_recipes, GLOB.transit_tube_recipes))
		for(var/group in groups)
			if(recipe in groups[group])
				return group
	return "unknown"

/// Returns an assoc list of direction word to whether it is the flipped form, for the directions the recipe can be placed in.
/proc/ai_api_rpd_get_directions(datum/pipe_info/recipe)
	var/list/directions = list()
	for(var/list/row in recipe.get_preview(null, FALSE))
		directions[row["dir"]] = row["flipped"] ? TRUE : FALSE
	return directions

/// Returns whether the recipe can be built on the layer: layers 1 and 5 only take some pieces, as the RPD itself checks. Disposals and transit have no layers.
/proc/ai_api_rpd_layer_allowed(obj/item/pipe_dispenser/rpd, datum/pipe_info/recipe, layer)
	if(rpd.category != AI_API_RPD_CATEGORY_ATMOS)
		return TRUE
	return recipe.all_layers || !(layer in AI_API_RPD_LIMITED_LAYERS)

/// Returns the single layer the RPD builds on, or 0 if it builds on several.
/proc/ai_api_rpd_get_layer(obj/item/pipe_dispenser/rpd)
	var/list/layers = rpd.get_active_pipe_layers()
	return length(layers) == 1 ? layers[1] : 0

/// Returns the RPD's settings as one line of text.
/proc/ai_api_rpd_describe(obj/item/pipe_dispenser/rpd)
	var/category_name = "atmos"
	var/list/categories = AI_API_RPD_CATEGORIES
	for(var/name in categories)
		if(categories[name] == rpd.category)
			category_name = name
	var/layer_text = rpd.category == AI_API_RPD_CATEGORY_ATMOS ? " Layer [english_list(rpd.get_active_pipe_layers())]." : ""
	var/flip_text = rpd.p_flipped ? " (flipped)" : ""
	var/wrench_text = (rpd.mode & AI_API_RPD_WRENCH_MODE) ? "on" : "off"
	return "RPD: [category_name] / [ai_api_rpd_get_group(rpd.recipe)] / [strip_html_simple(rpd.recipe.name, AI_API_BORG_MAX_QUERY_LENGTH)]. Direction [dir2text(rpd.p_dir)][flip_text].[layer_text] Colour [rpd.paint_color]. Wrench mode [wrench_text]."
