/// Chases something and keeps hitting it with the active item.
/datum/ai_api_tool/borg_action/engage
	name = "cyborg_engage"
	description = "Chase a visible creature or object, hitting it with active item until down or destroyed. Gives up if lost or after a minute. Returns at once." + AI_API_BORG_HARM_WARNING

/datum/ai_api_tool/borg_action/engage/build_input_schema()
	return make_schema(list("target" = text_property("Name of a creature or thing you can see.", AI_API_BORG_MAX_QUERY_LENGTH), "until" = make_until_schema()), list("target"))

/datum/ai_api_tool/borg_action/engage/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/until = get_until(borg, input)
	if(istype(until, /datum/ai_api_tool_result))
		return until
	var/obj/item/active_item = borg.get_active_held_item()
	if(!active_item)
		return error("You have no active item. Equip one with cyborg_select_tool first, using a name from cyborg_status.")
	var/list/resolved = resolve_named_target(borg, input, "target", "Say what to engage.")
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/atom/target = resolved[1]
	var/kill_refusal = check_kill_target(borg, target, until, resolved[2])
	if(kill_refusal)
		return kill_refusal
	var/item_name = strip_html_simple(active_item.name, AI_API_BORG_MAX_QUERY_LENGTH)
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_ENGAGE, target, "Engaging [resolved[2]] with [item_name]", until == AI_API_UNTIL_DEAD ? "[resolved[2]] is dead." : "[resolved[2]] is down or destroyed.", AI_API_BORG_COMBAT_TIMEOUT))
		return error("You cannot engage [resolved[2]]: it vanished or you cannot start a task now. Check cyborg_look and try again.")
	controller.begin_chase(target, until == AI_API_UNTIL_DEAD)
	return success("Engaging [resolved[2]] with [item_name]. Use cyborg_stop to call it off.")

/// Shoots at something from a distance with the active gun.
/datum/ai_api_tool/borg_action/fire_at
	name = "cyborg_fire_at"
	description = "Shoot a visible creature or object with your active ranged item until down or destroyed. Gives up if gun empties or after a minute. Returns at once; told how it ended." + AI_API_BORG_HARM_WARNING

/datum/ai_api_tool/borg_action/fire_at/build_input_schema()
	return make_schema(list("target" = text_property("Name of a creature or thing you can see.", AI_API_BORG_MAX_QUERY_LENGTH), "until" = make_until_schema()), list("target"))

/datum/ai_api_tool/borg_action/fire_at/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/until = get_until(borg, input)
	if(istype(until, /datum/ai_api_tool_result))
		return until
	var/obj/item/gun/gun = borg.get_active_held_item()
	if(!istype(gun))
		return error("Your active item is not a ranged weapon. Equip a gun with cyborg_select_tool, or use cyborg_engage to hit things up close.")
	if(!gun.can_shoot())
		return error("Your [strip_html_simple(gun.name, AI_API_BORG_MAX_QUERY_LENGTH)] cannot fire: it is out of charge or broken. Recharge it (a recharging station or charger), equip another gun, or use cyborg_engage.")
	var/list/resolved = resolve_named_target(borg, input, "target", "Say what to shoot.")
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/atom/target = resolved[1]
	var/kill_refusal = check_kill_target(borg, target, until, resolved[2])
	if(kill_refusal)
		return kill_refusal
	var/gun_name = strip_html_simple(gun.name, AI_API_BORG_MAX_QUERY_LENGTH)
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_FIRE_AT, target, "Shooting [resolved[2]] with [gun_name]", until == AI_API_UNTIL_DEAD ? "[resolved[2]] is dead." : "[resolved[2]] is down or destroyed.", AI_API_BORG_COMBAT_TIMEOUT))
		return error("You cannot shoot [resolved[2]]: it vanished or you cannot start a task now. Check cyborg_look and try again.")
	controller.begin_chase(target, until == AI_API_UNTIL_DEAD)
	return success("Shooting [resolved[2]] with [gun_name]. Use cyborg_stop to cease fire.")
