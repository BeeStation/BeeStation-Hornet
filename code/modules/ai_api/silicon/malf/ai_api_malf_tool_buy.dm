/// Buys a module through the same purchase code as the human interface.
/datum/ai_api_tool/malf/buy_module
	name = "malf_buy_module"
	description = "Malfunctioning AI only. Buys a module with processing power, exactly as the module menu does. Use malf_list_modules for names and costs."

/datum/ai_api_tool/malf/buy_module/build_input_schema()
	return make_schema(list(
		"name" = text_property("Module name from malf_list_modules.", AI_API_MALF_MAX_NAME_LENGTH),
	), list("name"))

/datum/ai_api_tool/malf/buy_module/execute_malf(datum/ai_api_brain/brain, mob/living/silicon/ai/ai, list/input)
	var/wanted = get_text_arg(input, "name", AI_API_MALF_MAX_NAME_LENGTH)
	if(!wanted)
		return error("\"name\" is missing, empty or too long. Give a module name from malf_list_modules.")
	var/datum/module_picker/picker = ai.malf_picker
	var/list/modules = ai_api_get_buyable_modules(picker)
	var/list/names = ai_api_get_names(modules)
	var/index = ai_api_match_name(names, wanted)
	if(!index)
		return error("No single module matches \"[wanted]\": nothing matched or several did. Some modules: [ai_api_name_suggestions(names)].")
	var/datum/ai_module/module = modules[index]
	if(module.cost > picker.processing_time)
		return error("[module.name] costs [module.cost] but you have only [picker.processing_time] processing power. Hack APCs with malf_hack_apc to gain more.")
	var/power_before = picker.processing_time
	picker.purchase_module(ai, module)
	if(picker.processing_time == power_before)
		return error("The purchase of [module.name] did not go through. Check malf_list_modules; it may already be owned or unavailable.")
	SSai_api.log_activity(brain.source_name, AI_API_ACTIVITY_CONTROL, "Bought malf module [module.name] for [module.cost].")
	return success("Bought [module.name] for [module.cost]. Processing power left: [picker.processing_time].")
