/**
 * The volatile context block of the cyborg brain.
 *
 * It is read when events start a step and stored in the history with them (see ai_api_brain_chain.dm). It never moves
 * or changes afterwards, so it does not break the prompt cache.
 */

/datum/ai_api_brain/cyborg/get_trailing_context()
	var/base_context = ..()
	var/list/sections = list()
	for(var/section in get_context_sections())
		if(section) // Optional sections, like the current task, return "" when they do not apply.
			sections += section
	return trim("[base_context]\n[sections.Join("\n")]")

/// Returns the sections of the context block, in order. Add a section by adding an entry here.
/datum/ai_api_brain/cyborg/proc/get_context_sections()
	return list(
		get_laws_section(),
		get_connected_ai_text(),
		get_model_text(),
		get_status_text(),
		get_location_text(),
		get_task_text(),
		task_list?.get_context_text(),
		get_watch_section(),
		get_reflex_section(),
	)

/**
 * Returns what the cyborg's behaviour controller is doing, or "" when it is doing nothing.
 *
 * A hook: the cyborg controller overrides this to describe its current task.
 */
/datum/ai_api_brain/cyborg/proc/get_task_text()
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(pawn)
	return controller?.get_task_text() || ""

/// Returns the name of the connected AI, who is the cyborg's superior.
/datum/ai_api_brain/cyborg/proc/get_connected_ai_text()
	var/mob/living/silicon/robot/robot_pawn = pawn
	var/mob/living/silicon/ai/connected_ai = robot_pawn.connected_ai
	if(!connected_ai)
		return AI_API_CYBORG_NO_AI_TEXT
	return "Your connected AI is [escape_untrusted_text(connected_ai.real_name, AI_API_SILICON_MAX_NAME_LENGTH)]. Per your laws and policy it is your superior: obey its orders and ask it questions on binary (say_radio channel Binary)."

/// Returns the cyborg's name, module and the items it has equipped.
/datum/ai_api_brain/cyborg/proc/get_model_text()
	var/mob/living/silicon/robot/robot_pawn = pawn
	if(robot_pawn.model?.type == /obj/item/robot_model)
		return "You are [escape_untrusted_text(robot_pawn.real_name, AI_API_SILICON_MAX_NAME_LENGTH)]. [AI_API_CYBORG_DEFAULT_MODEL_TEXT]"
	var/model_name = robot_pawn.model ? escape_untrusted_text(robot_pawn.model.name, AI_API_SILICON_MAX_NAME_LENGTH) : "none"
	var/list/item_names = list()
	for(var/obj/item/held_item in robot_pawn.held_items)
		if(length(item_names) >= AI_API_CYBORG_MAX_CONTEXT_ITEMS)
			break
		item_names += escape_untrusted_text(held_item.name, AI_API_SILICON_MAX_NAME_LENGTH)
	return "You are [escape_untrusted_text(robot_pawn.real_name, AI_API_SILICON_MAX_NAME_LENGTH)], a [model_name] cyborg. Active module items: [length(item_names) ? english_list(item_names) : "none"]."

/// Returns health, charge and whether the cyborg is locked down.
/datum/ai_api_brain/cyborg/proc/get_status_text()
	var/mob/living/silicon/robot/robot_pawn = pawn
	var/health_percent = robot_pawn.maxHealth ? round(100 * robot_pawn.health / robot_pawn.maxHealth) : 0
	var/charge_percent = robot_pawn.cell?.maxcharge ? round(100 * robot_pawn.cell.charge / robot_pawn.cell.maxcharge) : 0
	return "Health [health_percent]%, charge [charge_percent]%[robot_pawn.lockcharge ? ", LOCKED DOWN" : ""]."

/// Returns the area and coordinates of the cyborg.
/datum/ai_api_brain/cyborg/proc/get_location_text()
	var/turf/here = get_turf(pawn)
	if(!here)
		return "Location unknown."
	return "Location: [get_area_name(pawn, TRUE)] ([here.x], [here.y], [here.z])."
