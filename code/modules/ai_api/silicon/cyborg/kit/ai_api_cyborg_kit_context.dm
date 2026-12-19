/**
 * Returns the context line that names everything the cyborg carries, or "" when it has no module yet.
 *
 * A context section for the cyborg brain: the model had believed that only the items in its hands existed.
 */
/datum/ai_api_brain/cyborg/proc/get_module_items_text()
	var/mob/living/silicon/robot/robot_pawn = pawn
	if(!robot_pawn.model || robot_pawn.model.type == /obj/item/robot_model || !length(robot_pawn.model.modules))
		return ""
	return "Items you carry, equipped first (all are yours: cyborg_use_item takes out and uses any of them): [ai_api_cyborg_module_items_text(robot_pawn, AI_API_CYBORG_ITEM_NAME_LENGTH, AI_API_CYBORG_CONTEXT_MODULE_ITEMS_MAX)]."
