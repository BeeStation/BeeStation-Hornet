/// Shows the malfunction state: processing power, owned abilities and what can be bought.
/datum/ai_api_tool/malf/status
	name = "malf_status"
	description = "Malfunctioning AI only. Shows your processing power, the abilities you own with uses left, cooldowns, and which modules you can afford."

/datum/ai_api_tool/malf/status/execute_malf(datum/ai_api_brain/brain, mob/living/silicon/ai/ai, list/input)
	var/list/lines = ai_api_get_malf_context(ai, ai.mind.has_antag_datum(/datum/antagonist/malf_ai))
	var/list/affordable = list()
	for(var/datum/ai_module/module as anything in ai_api_get_buyable_modules(ai.malf_picker))
		if(module.cost <= ai.malf_picker.processing_time)
			affordable += "[module.name] ([module.cost])"
	lines += "Affordable now: [length(affordable) ? affordable.Join(", ") : "nothing"]."
	return success(lines.Join("\n"))

/// Lists the modules that can be bought.
/datum/ai_api_tool/malf/list_modules
	name = "malf_list_modules"
	description = "Malfunctioning AI only. Lists the modules you can still buy with processing power: name, cost, category and what it does."

/datum/ai_api_tool/malf/list_modules/execute_malf(datum/ai_api_brain/brain, mob/living/silicon/ai/ai, list/input)
	var/list/modules = ai_api_get_buyable_modules(ai.malf_picker)
	var/list/lines = list("Processing power: [ai.malf_picker.processing_time].")
	for(var/index in 1 to min(length(modules), AI_API_MALF_MAX_LISTED_MODULES))
		var/datum/ai_module/module = modules[index]
		lines += "[module.name] | cost [module.cost] | [module.category] | [copytext(module.description, 1, AI_API_MALF_MAX_DESCRIPTION_LENGTH)]"
	if(length(modules) > AI_API_MALF_MAX_LISTED_MODULES)
		lines += "[length(modules) - AI_API_MALF_MAX_LISTED_MODULES] more not shown."
	return success(lines.Join("\n"))
