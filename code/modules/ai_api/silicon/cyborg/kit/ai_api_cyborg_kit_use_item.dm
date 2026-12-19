/**
 * Takes a module item out, whatever is in the cyborg's hands, and uses it on a target: select and use in one call.
 *
 * The use itself is cyborg_use_tool_on's: the same target rules, walking and click.
 */
/datum/ai_api_tool/borg_action/use_tool_on/use_item
	name = "cyborg_use_item"
	description = "Use any carried item on a visible thing or tile (direction, \"here\"). Equips it, stowing another if needed. Walks up first; returns at once."

/datum/ai_api_tool/borg_action/use_tool_on/use_item/build_input_schema()
	return make_schema(list(
		"item" = text_property("Name of an item you carry, as in cyborg_status.", AI_API_BORG_MAX_QUERY_LENGTH),
		"target" = text_property("Visible thing, or a direction or \"here\" for that tile.", AI_API_BORG_MAX_QUERY_LENGTH),
	), list("item", "target"))

/datum/ai_api_tool/borg_action/use_tool_on/use_item/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/query = get_text_arg(input, "item", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "item", AI_API_BORG_MAX_QUERY_LENGTH)] Give the name of an item you carry, as listed by cyborg_status.")
	var/list/found = resolve_module_item(borg, query)
	if(istype(found, /datum/ai_api_tool_result))
		return found
	if(!ai_api_cyborg_equip_and_select(borg, found[1]))
		return error("Could not equip [found[2]]: it may be broken or in use. Try another item.")
	return ..()
