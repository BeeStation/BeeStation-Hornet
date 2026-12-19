// The cyborg's side of the activity log sidebar (see code/modules/ai_api/ai_api_active_items.dm).

/// The cyborg's running task goes first.
/datum/ai_api_brain/cyborg/get_active_items()
	. = ..()
	var/datum/ai_controller/ai_api_cyborg/controller = pawn?.ai_controller
	if(!istype(controller) || !controller.task_kind)
		return
	var/list/items = .
	items.Insert(1, list(ai_api_make_active_item(AI_API_ACTIVE_KIND_TASK, controller.task_kind, controller.blackboard[BB_API_BORG_TASK_STATUS], controller.task_deadline)))
