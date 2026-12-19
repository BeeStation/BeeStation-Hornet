// Readers for reagents and chemical reactions.

/// Returns the lines get_game_data shows for a reagent, including the reactions that make or use it.
/datum/ai_api_game_describer/proc/describe_reagent(path)
	var/datum/reagent/reagent_type = path
	var/list/lines = list(description_line(AI_API_GAME_CATEGORY_REAGENT, path))
	lines += field("Taste", clean_text(initial(reagent_type.taste_description), AI_API_GAME_SUMMARY_LENGTH))
	lines += "Metabolization rate: [initial(reagent_type.metabolization_rate)] units per tick"
	var/overdose = initial(reagent_type.overdose_threshold)
	lines += "Overdose threshold: [overdose ? "[overdose] units" : "none"]"
	var/datum/reagent/instance = GLOB.chemical_reagents_list?[path]
	var/list/addictions = instance?.addiction_types
	if(length(addictions))
		lines += field("Addictive", join_capped(format_type_amounts(addictions)))
	lines += field("Made by", join_capped(get_reactions_involving(path, TRUE)))
	lines += field("Used in", join_capped(get_reactions_involving(path, FALSE)))
	return lines

/// Returns one equation string for each reaction that produces the reagent, or consumes it when producing is FALSE.
/datum/ai_api_game_describer/proc/get_reactions_involving(reagent_path, producing)
	var/list/equations = list()
	for(var/reaction_path in GLOB.chemical_reactions_list)
		var/datum/chemical_reaction/reaction = GLOB.chemical_reactions_list[reaction_path]
		var/list/side = producing ? reaction.results : reaction.required_reagents
		if(side?[reagent_path])
			equations += describe_reaction_equation(reaction_path)
	return equations

/// Returns the lines get_game_data shows for a chemical reaction.
/datum/ai_api_game_describer/proc/describe_reaction(path)
	var/datum/chemical_reaction/reaction = GLOB.chemical_reactions_list?[path]
	if(!reaction)
		return list("Reaction data is not available yet.")
	var/list/lines = list()
	lines += field("Requires", join_capped(format_type_amounts(reaction.required_reagents)))
	lines += field("Produces", join_capped(format_type_amounts(reaction.results)))
	lines += field("Catalysts", join_capped(format_type_amounts(reaction.required_catalysts)))
	if(reaction.required_temp)
		lines += "Temperature: [reaction.is_cold_recipe ? "at most" : "at least"] [reaction.required_temp] K"
	if(ispath(reaction.required_container))
		lines += field("Container", get_any_type_name(reaction.required_container))
	lines += field("Hints", join_capped(reaction.hints))
	return lines

/// Returns a name for a reaction: its own, or its first product, or the end of its path.
/datum/ai_api_game_describer/proc/get_reaction_name(path)
	var/datum/chemical_reaction/reaction = GLOB.chemical_reactions_list?[path]
	if(reaction?.name)
		return clean_text(reaction.name, AI_API_GAME_SUMMARY_LENGTH)
	var/list/products = reaction?.results
	if(length(products))
		return "[get_any_type_name(products[1])] reaction"
	var/path_text = "[path]"
	return copytext(path_text, GLOB.ai_api_game_index.find_last_slash(path_text) + 1)

/// Returns "2 Water + 1 Sugar -> 3 Syrup" for a reaction.
/datum/ai_api_game_describer/proc/describe_reaction_equation(path)
	var/datum/chemical_reaction/reaction = GLOB.chemical_reactions_list?[path]
	if(!reaction)
		return ""
	var/list/inputs = list()
	for(var/reagent in reaction.required_reagents)
		inputs += "[reaction.required_reagents[reagent]] [get_any_type_name(reagent)]"
	var/list/outputs = list()
	for(var/product in reaction.results)
		outputs += "[reaction.results[product]] [get_any_type_name(product)]"
	return "[jointext(inputs, " + ")] -> [length(outputs) ? jointext(outputs, " + ") : "no reagent"]"
