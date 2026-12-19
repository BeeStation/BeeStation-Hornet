/**
 * Works the cyborg's rapid pipe dispenser: choose what it lays, then build or destroy with it.
 *
 * Settings go through the same vars the RPD's interface sets (see ai_api_cyborg_kit_rpd_settings.dm). Building and
 * destroying are cyborg_use_tool_on with the RPD in hand, so the RPD's own click path, checks and timing apply.
 */
/datum/ai_api_tool/borg_action/use_tool_on/rpd
	name = "cyborg_rpd"
	description = "Rapid pipe dispenser: set recipe, direction, layer, colour; status; build or destroy adjacent; wrench_mode on/off. Equips it. Build returns at once."

/datum/ai_api_tool/borg_action/use_tool_on/rpd/build_input_schema()
	return make_schema(list(
		"action" = choice_property("set, status, build, destroy or wrench_mode. Set first, then build.", AI_API_RPD_ACTIONS),
		"category" = choice_property("set: atmos (default), disposal or transit.", assoc_to_keys(AI_API_RPD_CATEGORIES)),
		"recipe" = text_property("set: piece name, e.g. Pipe, Gas Pump, Manifold. Wrong name lists them.", AI_API_BORG_MAX_QUERY_LENGTH),
		"direction" = text_property("set: north/south/east/west (diagonals bend or flip). Wrong lists them.", AI_API_BORG_MAX_QUERY_LENGTH),
		"layer" = number_property("set: atmos layer 1-5, default 3; 1 and 5 take few pieces.", AI_API_RPD_MIN_LAYER, AI_API_RPD_MAX_LAYER),
		"color" = text_property("set: pipe colour name, e.g. green, cyan, red.", AI_API_BORG_MAX_QUERY_LENGTH),
		"target" = text_property("build/destroy: direction, \"here\", or a loose piece you see.", AI_API_BORG_MAX_QUERY_LENGTH),
		"enabled" = list("type" = "boolean", "description" = "wrench_mode: true to wrench each piece down."),
	), list("action"))

/datum/ai_api_tool/borg_action/use_tool_on/rpd/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/action = get_choice_arg(input, "action", AI_API_RPD_ACTIONS)
	if(!action)
		return error("The \"action\" argument must be one of: [english_list(AI_API_RPD_ACTIONS)]. Set what to lay, then build.")
	var/obj/item/pipe_dispenser/rpd = ai_api_cyborg_find_rpd(borg)
	if(!rpd)
		return error("You carry no RPD (rapid pipe dispenser). Engineering models carry one.")
	switch(action)
		if(AI_API_RPD_ACTION_STATUS)
			return success(ai_api_rpd_describe(rpd))
		if(AI_API_RPD_ACTION_SET)
			return apply_settings(rpd, input)
		if(AI_API_RPD_ACTION_WRENCH_MODE)
			return set_wrench_mode(rpd, input)
	var/datum/ai_api_tool_result/blocked = prepare_work(borg, rpd, action, input)
	if(blocked)
		return blocked
	return ..()

/// Returns an error result for an RPD setting argument that is present but wrong, or null if it is fine or absent.
/datum/ai_api_tool/borg_action/use_tool_on/rpd/proc/get_setting_problem(list/input, key, max_length)
	if(isnull(input?[key]) || get_text_arg(input, key, max_length))
		return null
	return error("[describe_text_arg_problem(input, key, max_length)] Leave it out to keep the current one.")

/// Returns list(category, recipe) the set action chooses, or an error result.
/datum/ai_api_tool/borg_action/use_tool_on/rpd/proc/resolve_recipe(obj/item/pipe_dispenser/rpd, list/input)
	var/category = rpd.category
	if(!isnull(input?["category"]))
		var/list/categories = AI_API_RPD_CATEGORIES
		var/category_name = get_choice_arg(input, "category", assoc_to_keys(categories))
		if(!category_name)
			return error("category must be one of: [english_list(assoc_to_keys(categories))].")
		category = categories[category_name]
	var/list/recipes = ai_api_rpd_get_recipes(category)
	var/query = get_text_arg(input, "recipe", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		var/datum/pipe_info/kept = category == rpd.category ? rpd.recipe : recipes[recipes[1]]
		return list(category, kept)
	var/list/matches = find_matches(assoc_to_keys(recipes), query)
	if(!length(matches))
		return error("There is no piece called \"[strip_html_simple(query, AI_API_BORG_MAX_QUERY_LENGTH)]\" in that category. Pieces: [describe_candidates(assoc_to_keys(recipes), AI_API_RPD_MAX_LISTED_RECIPES)].")
	if(length(matches) > 1)
		return error("\"[strip_html_simple(query, AI_API_BORG_MAX_QUERY_LENGTH)]\" matches several pieces: [describe_candidates(matches)]. Use the full name.")
	return list(category, recipes[matches[1]])

/// Returns list(direction, flipped) for the direction argument and the recipe, or an error result. Without the argument, the current direction is kept if the recipe did not change.
/datum/ai_api_tool/borg_action/use_tool_on/rpd/proc/resolve_direction(obj/item/pipe_dispenser/rpd, datum/pipe_info/recipe, list/input)
	var/query = get_text_arg(input, "direction", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return recipe == rpd.recipe ? list(rpd.p_dir, rpd.p_flipped) : list(NORTH, FALSE)
	var/list/directions = ai_api_rpd_get_directions(recipe)
	var/word = LOWER_TEXT(query)
	if(isnull(directions[word]))
		return error("\"[recipe.name]\" cannot point \"[strip_html_simple(query, AI_API_BORG_MAX_QUERY_LENGTH)]\". It takes: [english_list(assoc_to_keys(directions))]. A diagonal bends a pipe, or flips a device.")
	return list(text2dir(word), directions[word])

/// Returns the layer to use, or an error result. Without the argument the current layer is kept, and a recipe that cannot use it is refused.
/datum/ai_api_tool/borg_action/use_tool_on/rpd/proc/resolve_layer(obj/item/pipe_dispenser/rpd, datum/pipe_info/recipe, category, list/input)
	var/layer = ai_api_rpd_get_layer(rpd) || 3
	if(!isnull(input?["layer"]))
		layer = get_number_arg(input, "layer", AI_API_RPD_MIN_LAYER, AI_API_RPD_MAX_LAYER)
		if(isnull(layer) || layer != round(layer))
			return error("layer must be a whole number from [AI_API_RPD_MIN_LAYER] to [AI_API_RPD_MAX_LAYER].")
	if(category == AI_API_RPD_CATEGORY_ATMOS && !recipe.all_layers && (layer in AI_API_RPD_LIMITED_LAYERS))
		return error("[recipe.name] cannot be built on layer [layer]. Use layer 2, 3 or 4 (set layer in the same call).")
	return layer

/// Checks every setting, then applies them all, so a wrong one changes nothing. Returns the result for the model.
/datum/ai_api_tool/borg_action/use_tool_on/rpd/proc/apply_settings(obj/item/pipe_dispenser/rpd, list/input)
	var/list/setting_keys = list("category", "recipe", "direction", "layer", "color")
	var/any_setting = FALSE
	for(var/key in setting_keys)
		any_setting ||= !isnull(input?[key])
	if(!any_setting)
		return error("Say what to set: recipe, direction, layer, color or category. status shows the current settings.")
	var/datum/ai_api_tool_result/problem = get_setting_problem(input, "recipe", AI_API_BORG_MAX_QUERY_LENGTH) || get_setting_problem(input, "direction", AI_API_BORG_MAX_QUERY_LENGTH) || get_setting_problem(input, "color", AI_API_BORG_MAX_QUERY_LENGTH)
	if(problem)
		return problem
	var/list/chosen = resolve_recipe(rpd, input)
	if(istype(chosen, /datum/ai_api_tool_result))
		return chosen
	var/list/facing = resolve_direction(rpd, chosen[2], input)
	if(istype(facing, /datum/ai_api_tool_result))
		return facing
	var/layer = resolve_layer(rpd, chosen[2], chosen[1], input)
	if(istype(layer, /datum/ai_api_tool_result))
		return layer
	var/paint = LOWER_TEXT(get_text_arg(input, "color", AI_API_BORG_MAX_QUERY_LENGTH) || rpd.paint_color)
	if(isnull(GLOB.pipe_paint_colors[paint]))
		return error("There is no pipe colour \"[strip_html_simple(paint, AI_API_BORG_MAX_QUERY_LENGTH)]\". Colours: [english_list(assoc_to_keys(GLOB.pipe_paint_colors))].")
	rpd.category = chosen[1]
	rpd.recipe = chosen[2]
	rpd.p_dir = facing[1]
	rpd.p_flipped = facing[2]
	rpd.pipe_layers = 1 << (layer - 1)
	rpd.paint_color = paint
	playsound(rpd, 'sound/effects/pop.ogg', 50, FALSE)
	return success("Set. [ai_api_rpd_describe(rpd)]")

/// Turns the RPD's wrench mode on or off, as its interface does.
/datum/ai_api_tool/borg_action/use_tool_on/rpd/proc/set_wrench_mode(obj/item/pipe_dispenser/rpd, list/input)
	var/enabled = get_bool_arg(input, "enabled")
	if(isnull(enabled))
		return error(describe_bool_arg_problem(input, "enabled"))
	if(enabled)
		rpd.mode |= AI_API_RPD_WRENCH_MODE
	else
		rpd.mode &= ~AI_API_RPD_WRENCH_MODE
	return success("Wrench mode is now [enabled ? "on: pieces are wrenched down as they are built" : "off: pieces are left loose and carry no gas"].")

/// Returns whether the RPD's click deletes the thing: loose pipes, constructs and meters, and placed atmos machinery only with the unwrench upgrade.
/datum/ai_api_tool/borg_action/use_tool_on/rpd/proc/can_destroy(obj/item/pipe_dispenser/rpd, atom/target)
	if(istype(target, /obj/machinery/atmospherics))
		return !!(rpd.upgrade_flags & RPD_UPGRADE_UNWRENCH)
	return istype(target, /obj/item/pipe) || istype(target, /obj/structure/disposalconstruct) || istype(target, /obj/structure/c_transit_tube) || istype(target, /obj/structure/c_transit_tube_pod) || istype(target, /obj/item/pipe_meter) || istype(target, /obj/structure/disposalpipe/broken)

/// Checks the target of a build or destroy and equips the RPD. Returns an error result, or null when the click can start.
/datum/ai_api_tool/borg_action/use_tool_on/rpd/proc/prepare_work(mob/living/silicon/robot/borg, obj/item/pipe_dispenser/rpd, action, list/input)
	var/query = get_text_arg(input, "target", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "target", AI_API_BORG_MAX_QUERY_LENGTH)] Give a direction, \"here\", or the name of a piece you see.")
	var/problem = action == AI_API_RPD_ACTION_BUILD ? get_build_problem(borg, rpd, query) : get_destroy_problem(borg, rpd, query)
	if(problem)
		return error(problem)
	if(!ai_api_cyborg_equip_and_select(borg, rpd))
		return error("Could not equip the RPD: it may be broken or in use. Try cyborg_select_tool first.")
	return null

/// Returns why the RPD cannot build on the tile now, or null. Pieces are built on the tile next to you.
/datum/ai_api_tool/borg_action/use_tool_on/rpd/proc/get_build_problem(mob/living/silicon/robot/borg, obj/item/pipe_dispenser/rpd, query)
	var/list/parsed = ai_api_cyborg_parse_coordinates(query)
	if(parsed)
		var/turf/tile = locate(clamp(parsed[1], 1, world.maxx), clamp(parsed[2], 1, world.maxy), borg.z)
		if(!tile || get_dist(borg, tile) > 1)
			return "That tile is not next to you. Walk beside it with cyborg_move_to, then build, or name a direction such as east."
	var/layer = ai_api_rpd_get_layer(rpd)
	if(layer && !ai_api_rpd_layer_allowed(rpd, rpd.recipe, layer))
		return "[rpd.recipe.name] cannot be built on layer [layer]. Use cyborg_rpd set with layer 2, 3 or 4."
	return null

/// Returns why the RPD cannot destroy the named thing, or null.
/datum/ai_api_tool/borg_action/use_tool_on/rpd/proc/get_destroy_problem(mob/living/silicon/robot/borg, obj/item/pipe_dispenser/rpd, query)
	var/list/resolved = resolve_visible(borg, query)
	if(istype(resolved, /datum/ai_api_tool_result))
		var/datum/ai_api_tool_result/failure = resolved
		return failure.text
	if(!can_destroy(rpd, resolved[1]))
		return "The RPD only deletes loose pieces (pipes, disposal and transit parts, meters), not [resolved[2]]. To remove a pipe or device that is placed, unwrench it with the wrench or use cyborg_pipe_device."
	return null
