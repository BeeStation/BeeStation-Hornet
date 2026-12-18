/// Shared checks of the item option tools: the cyborg, the item in its hand and the adapter for that item.
/datum/ai_api_tool/borg_action/item_option

/// Returns list(item, adapter, options) for the cyborg's active item, or an error result. Check with istype(, /datum/ai_api_tool_result).
/datum/ai_api_tool/borg_action/item_option/proc/get_active_item_options(mob/living/silicon/robot/borg)
	var/problem = ai_api_cyborg_get_problem(borg)
	if(problem)
		return error(problem)
	var/obj/item/item = borg.module_active
	if(!item)
		return error("You have no active item. Equip one with cyborg_select_tool.")
	var/datum/ai_api_cyborg_item_adapter/adapter = ai_api_cyborg_get_item_adapter(item)
	if(!adapter)
		return error("[item_name(item)] has no options to choose. If it changes mode when used, use it on yourself.")
	var/list/options = adapter.get_options(item, borg)
	if(!length(options))
		return error("[item_name(item)] has no options to choose right now.")
	return list(item, adapter, options)

/// Returns the item's name as safe text.
/datum/ai_api_tool/borg_action/item_option/proc/item_name(obj/item/item)
	return strip_html_simple(item.name, AI_API_BORG_MAX_QUERY_LENGTH)

/// Lists the modes, reagents or other options of the active item and which one is set.
/datum/ai_api_tool/borg_action/item_option/list_options
	name = "cyborg_item_options"
	description = "List the options of your active item, such as the reagent of a hypospray or the mode of an RCD, and which is set. Equip the item with cyborg_select_tool first."

/datum/ai_api_tool/borg_action/item_option/list_options/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(!istype(borg))
		return borg
	var/list/found = get_active_item_options(borg)
	if(istype(found, /datum/ai_api_tool_result))
		return found
	var/obj/item/item = found[1]
	var/datum/ai_api_cyborg_item_adapter/adapter = found[2]
	var/list/options = found[3]
	var/list/shown = list()
	for(var/i in 1 to min(length(options), AI_API_CYBORG_MAX_LISTED_OPTIONS))
		shown += options[i]
	var/current = adapter.get_current_option(item, borg)
	return success("[item_name(item)]. Set to: [current ? strip_html_simple(current, AI_API_BORG_MAX_QUERY_LENGTH) : "none"]. Options: [english_list(shown)]")

/// Sets an option of the active item by name, as choosing it in the item's menu would.
/datum/ai_api_tool/borg_action/item_option/set_option
	name = "cyborg_set_item_option"
	description = "Choose an option of your active item by name, as picking it from the item's menu would. Names are listed by cyborg_item_options."

/datum/ai_api_tool/borg_action/item_option/set_option/build_input_schema()
	return make_schema(list("option" = text_property("Name of one of the options listed by cyborg_item_options.", AI_API_BORG_MAX_QUERY_LENGTH)), list("option"))

/datum/ai_api_tool/borg_action/item_option/set_option/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(!istype(borg))
		return borg
	var/query = get_text_arg(input, "option", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("Say which option to choose.")
	query = strip_html_simple(query, AI_API_BORG_MAX_QUERY_LENGTH)
	var/list/found = get_active_item_options(borg)
	if(istype(found, /datum/ai_api_tool_result))
		return found
	var/obj/item/item = found[1]
	var/datum/ai_api_cyborg_item_adapter/adapter = found[2]
	var/list/matches = find_matches(found[3], query)
	if(!length(matches))
		return error("[item_name(item)] has no option called \"[query]\". Use cyborg_item_options to list them.")
	if(length(matches) > 1)
		return error("\"[query]\" matches several options: [describe_candidates(matches)]. Use a longer name.")
	var/option = matches[1]
	if(!adapter.set_option(item, borg, option))
		return error("Could not set [item_name(item)] to [option].")
	return success("[item_name(item)] is now set to [strip_html_simple(option, AI_API_BORG_MAX_QUERY_LENGTH)].")
