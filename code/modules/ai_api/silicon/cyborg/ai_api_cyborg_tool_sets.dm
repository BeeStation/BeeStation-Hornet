// What a cyborg's items say about the tools it needs. The tool groups of the cyborg brain use these checks, so a model gets
// the surgery, building, deconstruction and wire tools only if it carries the items they work with.

/// Returns TRUE if the cyborg has not chosen a model: its model is the bare base model.
/proc/ai_api_cyborg_has_default_model(mob/living/silicon/robot/borg)
	return !borg.model || borg.model.type == /obj/item/robot_model

/// Returns TRUE if a module of the cyborg is of the item type and, if a component type is given, has that component.
/proc/ai_api_cyborg_has_item(mob/living/silicon/robot/borg, item_type, component_type)
	for(var/obj/item/module as anything in borg.model?.modules)
		if(istype(module, item_type) && (!component_type || module.GetComponent(component_type)))
			return TRUE
	return FALSE

/// Returns TRUE if the cyborg carries a stack that one of the build kinds can use.
/proc/ai_api_cyborg_can_build(mob/living/silicon/robot/borg)
	var/list/kinds = ai_api_cyborg_build_kinds()
	for(var/kind_name in kinds)
		var/datum/ai_api_cyborg_build_kind/kind = kinds[kind_name]
		if(kind.find_stack(borg))
			return TRUE
	return FALSE

/// Returns TRUE if the cyborg carries a screwdriver, multitool or wirecutters.
/proc/ai_api_cyborg_has_wire_tools(mob/living/silicon/robot/borg)
	for(var/obj/item/module as anything in borg.model?.modules)
		if(module.tool_behaviour == TOOL_SCREWDRIVER || module.tool_behaviour == TOOL_MULTITOOL || module.tool_behaviour == TOOL_WIRECUTTER)
			return TRUE
	return FALSE
