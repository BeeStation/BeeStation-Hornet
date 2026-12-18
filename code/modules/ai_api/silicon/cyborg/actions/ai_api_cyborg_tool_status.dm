/// Reports the cyborg's current task, place, power and module items.
/datum/ai_api_tool/borg_action/status
	name = "cyborg_status"
	description = "Your current task and how it is going, your location, charge, the item in your hand and every item in your module."

/datum/ai_api_tool/borg_action/status/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_charged_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller)
		return error("Your task controller is gone, so your status is unavailable. Wait a moment and try again.")
	var/list/lines = list("Task: [controller.get_task_text()]")
	controller.take_last_result()
	if(controller.task_kind)
		lines += "Task kind: [controller.task_kind], running for [controller.get_task_elapsed_text()], target [controller.get_target_position_text() || "none"]. Cancel it with cyborg_stop."
	var/problem = ai_api_cyborg_get_problem(borg)
	if(problem)
		lines += "Cannot act: [problem]"
	lines += "Location: [describe_location(borg)]"
	lines += "Charge: [borg.cell ? "[round(borg.cell.percent())]%" : "no cell"]"
	lines += "Hand: [describe_hand(borg)]"
	lines += "Module items: [describe_modules(borg)]"
	lines += "Weapons: [ai_api_cyborg_describe_weapons(borg)]"
	return success(jointext(lines, "\n"))

/// Returns what the cyborg holds in each of its module slots.
/datum/ai_api_tool/borg_action/status/proc/describe_hand(mob/living/silicon/robot/borg)
	var/list/held = list()
	for(var/obj/item/item in borg.held_items)
		held += "[strip_html_simple(item.name, AI_API_BORG_MAX_QUERY_LENGTH)][item == borg.module_active ? " (active)" : ""]"
	if(!length(held))
		return "nothing equipped"
	return english_list(held)

/// Returns the names of the items in the cyborg's module, capped.
/datum/ai_api_tool/borg_action/status/proc/describe_modules(mob/living/silicon/robot/borg)
	var/list/names = assoc_to_keys(label(borg.model?.modules))
	if(!length(names))
		return "none"
	var/list/shown = list()
	for(var/i in 1 to min(length(names), AI_API_BORG_MAX_LISTED_MODULES))
		shown += names[i]
	var/more = length(names) - length(shown)
	return "[english_list(shown)][more > 0 ? " and [more] more" : ""]"

/// Takes an item from the cyborg's module into its hand and makes it the active one.
/datum/ai_api_tool/borg_action/select_tool
	name = "cyborg_select_tool"
	description = "Equip a module item by name and make it the active item. If all three slots are full, an inactive item is put back. Names are listed by cyborg_status."

/datum/ai_api_tool/borg_action/select_tool/build_input_schema()
	return make_schema(list("item" = text_property("Name of an item in your module.", AI_API_BORG_MAX_QUERY_LENGTH)), list("item"))

/datum/ai_api_tool/borg_action/select_tool/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/query = get_text_arg(input, "item", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("The \"item\" argument is missing or empty. Give the name of a module item, as listed by cyborg_status.")
	if(!borg.model)
		return error("You have no module yet, so you have no items. Choose a module first if you can.")
	var/list/module_items = label(borg.model.modules)
	var/list/matches = find_matches(assoc_to_keys(module_items), query)
	if(!length(matches))
		return error("Your module has no item called \"[strip_html_simple(query, AI_API_BORG_MAX_QUERY_LENGTH)]\". Your items: [describe_candidates(assoc_to_keys(module_items), AI_API_BORG_MAX_SUGGESTIONS)]. Use cyborg_status for the full list.")
	if(length(matches) > 1)
		return error("\"[strip_html_simple(query, AI_API_BORG_MAX_QUERY_LENGTH)]\" matches several items: [describe_candidates(matches)]. Repeat it with the full item name.")
	var/obj/item/item = module_items[matches[1]]
	if(!equip_and_select(borg, item))
		return error("Could not equip [matches[1]]: it may be broken or in use. Try another item, or put one away by equipping a different one.")
	return success("[matches[1]] is now your active item.")

/// Equips the item if it is not held and selects its slot, the way the module buttons do. Returns TRUE if it ends up active.
/datum/ai_api_tool/borg_action/select_tool/proc/equip_and_select(mob/living/silicon/robot/borg, obj/item/item)
	if(!borg.activated(item))
		make_room(borg)
		if(!borg.activate_module(item))
			return FALSE
	borg.select_module(borg.held_items.Find(item))
	return borg.module_active == item

/// Puts the first inactive item back in the module if every slot is taken.
/datum/ai_api_tool/borg_action/select_tool/proc/make_room(mob/living/silicon/robot/borg)
	for(var/slot in 1 to AI_API_BORG_SLOT_COUNT)
		if(!borg.held_items[slot])
			return
	for(var/slot in 1 to AI_API_BORG_SLOT_COUNT)
		var/obj/item/held = borg.held_items[slot]
		if(held != borg.module_active)
			borg.uneq_module(held)
			return
