// Readers for jobs, areas, research designs, crafting recipes and malf modules.

/// Returns the lines get_game_data shows for a job.
/datum/ai_api_game_describer/proc/describe_job(path)
	var/datum/job/job = find_job(path)
	var/datum/job/job_type = path
	var/list/lines = list(description_line(AI_API_GAME_CATEGORY_JOB, path))
	var/list/department_names = list()
	for(var/datum/department_group/department_type as anything in job?.departments_list)
		department_names += initial(department_type.department_name)
	lines += field("Departments", english_list(department_names, nothing_text = ""))
	lines += field("Supervisors", clean_text(initial(job_type.supervisors), AI_API_GAME_SUMMARY_LENGTH))
	if(job)
		lines += field("Access", get_access_desc(job.get_access()))
	lines += "Total positions: [job ? job.total_positions : initial(job_type.total_positions)]"
	return lines

/// Returns the job datum the job subsystem made for a type, or null.
/datum/ai_api_game_describer/proc/find_job(path)
	for(var/datum/job/job as anything in SSjob.all_occupations)
		if(job.type == path)
			return job
	return null

/// Returns the lines get_game_data shows for an area.
/datum/ai_api_game_describer/proc/describe_area(path)
	return list("On the station: [is_station_area(path) ? "yes" : "no"]")

/// Returns TRUE if the area type is part of the station map.
/datum/ai_api_game_describer/proc/is_station_area(path)
	return !!(path in GLOB.the_station_areas)

/// Returns the global design datum for a type, or null before research has loaded them.
/datum/ai_api_game_describer/proc/find_design(path)
	return SSresearch.techweb_designs[path]

/// Returns the name of a design: its own, or the item it builds.
/datum/ai_api_game_describer/proc/get_design_name(path)
	var/datum/design/design_type = path
	var/design_name = initial(design_type.name)
	if(!length(design_name))
		design_name = get_any_type_name(initial(design_type.build_path))
	return clean_text(design_name, AI_API_GAME_SUMMARY_LENGTH)

/// Returns the description of a design, or of the item it builds.
/datum/ai_api_game_describer/proc/get_design_description(path)
	var/datum/design/design = find_design(path)
	if(design)
		return design.get_description()
	var/datum/design/design_type = path
	var/atom/movable/built_type = initial(design_type.build_path)
	return ispath(built_type) ? initial(built_type.desc) : initial(design_type.desc)

/// Returns the lines get_game_data shows for a research design.
/datum/ai_api_game_describer/proc/describe_design(path)
	var/datum/design/design_type = path
	var/list/lines = list(description_line(AI_API_GAME_CATEGORY_DESIGN, path))
	lines += field("Builds", get_any_type_name(initial(design_type.build_path)))
	lines += field("Built in", english_list(get_build_machine_names(initial(design_type.build_type)), nothing_text = ""))
	var/datum/design/design = find_design(path)
	if(design)
		lines += field("Materials", join_capped(format_type_amounts(design.materials)))
	return lines

/// Returns the names of the production machines a build_type flag set allows.
/datum/ai_api_game_describer/proc/get_build_machine_names(build_type)
	var/static/list/machines = list(
		"circuit imprinter" = IMPRINTER,
		"protolathe" = PROTOLATHE,
		"autolathe" = AUTOLATHE,
		"exosuit fabricator" = MECHFAB,
		"biogenerator" = BIOGENERATOR,
		"limb grower" = LIMBGROWER,
		"smelter" = SMELTER,
		"nanite compiler" = NANITE_COMPILER,
		"component printer" = COMPONENT_PRINTER,
	)
	var/list/names = list()
	for(var/machine_name in machines)
		if(build_type & machines[machine_name])
			names += machine_name
	return names

/// Returns the recipe datum the crafting system registered for a type, or null.
/datum/ai_api_game_describer/proc/find_recipe(path)
	for(var/datum/crafting_recipe/recipe as anything in GLOB.crafting_recipes)
		if(recipe.type == path)
			return recipe
	return null

/// Returns the name of a recipe: its own, or the item it makes.
/datum/ai_api_game_describer/proc/get_recipe_name(path)
	var/datum/crafting_recipe/recipe_type = path
	var/recipe_name = initial(recipe_type.name)
	if(!length(recipe_name))
		recipe_name = get_any_type_name(initial(recipe_type.result))
	return clean_text(recipe_name, AI_API_GAME_SUMMARY_LENGTH)

/// Returns the description of a recipe, or of the item it makes.
/datum/ai_api_game_describer/proc/get_recipe_description(path)
	var/datum/crafting_recipe/recipe_type = path
	var/recipe_desc = initial(recipe_type.desc)
	if(length(recipe_desc))
		return recipe_desc
	var/atom/result_type = initial(recipe_type.result)
	return ispath(result_type) ? initial(result_type.desc) : ""

/// Returns the lines get_game_data shows for a crafting recipe.
/datum/ai_api_game_describer/proc/describe_recipe(path)
	var/datum/crafting_recipe/recipe_type = path
	var/list/lines = list(description_line(AI_API_GAME_CATEGORY_RECIPE, path))
	lines += field("Makes", get_any_type_name(initial(recipe_type.result)))
	var/datum/crafting_recipe/recipe = find_recipe(path)
	if(!recipe)
		return lines
	lines += field("Requires", join_capped(format_type_amounts(recipe.reqs)))
	var/list/tool_names = list()
	for(var/behaviour in recipe.tool_behaviors)
		tool_names += "[behaviour]"
	for(var/tool_path in recipe.tool_paths)
		tool_names += get_any_type_name(tool_path)
	lines += field("Tools", join_capped(tool_names))
	lines += field("Reagents needed", join_capped(format_type_amounts(recipe.chem_catalysts)))
	lines += "Crafting time: [recipe.time / (1 SECONDS)] seconds"
	return lines

/// Returns the lines get_game_data shows for a malf AI module.
/datum/ai_api_game_describer/proc/describe_ai_module(path)
	var/datum/ai_module/module_type = path
	var/list/lines = list(description_line(AI_API_GAME_CATEGORY_AI_MODULE, path))
	lines += field("Category", initial(module_type.category))
	lines += "Cost: [initial(module_type.cost)] processing power, [initial(module_type.one_purchase) ? "one purchase" : "can be bought repeatedly"]"
	return lines
