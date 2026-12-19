/// Reports the cyborg's current task, place, power and module items.
/datum/ai_api_tool/borg_action/status
	name = "cyborg_status"
	description = "Current task and progress, location, charge, what is in your hands and every item you carry (unheld items are still yours)."

/datum/ai_api_tool/borg_action/status/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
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
	lines += "In your hands now: [describe_hand(borg)]"
	lines += "Everything you carry, hands first (you can use any of it with cyborg_use_item; it is taken out for you): [describe_modules(borg)]"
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

/// Returns the items in the cyborg's module, equipped ones first, capped.
/datum/ai_api_tool/borg_action/status/proc/describe_modules(mob/living/silicon/robot/borg)
	return ai_api_cyborg_module_items_text(borg, AI_API_BORG_MAX_QUERY_LENGTH, AI_API_BORG_MAX_LISTED_MODULES)

/// Takes an item from the cyborg's module into its hand and makes it the active one.
/datum/ai_api_tool/borg_action/select_tool
	name = "cyborg_select_tool"
	description = "Equip a module item by name as active item. If all three slots are full, an inactive item is put back. Names: cyborg_status."

/datum/ai_api_tool/borg_action/select_tool/build_input_schema()
	return make_schema(list("item" = text_property("Name of an item in your module.", AI_API_BORG_MAX_QUERY_LENGTH)), list("item"))

/datum/ai_api_tool/borg_action/select_tool/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/query = get_text_arg(input, "item", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("The \"item\" argument is missing or empty. Give the name of a module item, as listed by cyborg_status.")
	var/list/found = resolve_module_item(borg, query)
	if(istype(found, /datum/ai_api_tool_result))
		return found
	if(!equip_and_select(borg, found[1]))
		return error("Could not equip [found[2]]: it may be broken or in use. Try another item, or put one away by equipping a different one.")
	return success("[found[2]] is now your active item.")

/// Equips the item if it is not held and selects its slot, the way the module buttons do. Returns TRUE if it ends up active.
/datum/ai_api_tool/borg_action/select_tool/proc/equip_and_select(mob/living/silicon/robot/borg, obj/item/item)
	return ai_api_cyborg_equip_and_select(borg, item)
