// Readers for the atom categories: items, machines, structures and mobs.

/// Returns the lines get_game_data shows for an item.
/datum/ai_api_game_describer/proc/describe_item(path)
	var/obj/item/item_type = path
	var/list/lines = list(description_line(AI_API_GAME_CATEGORY_ITEM, path))
	lines += "Force: [initial(item_type.force)], throwforce: [initial(item_type.throwforce)], size: [get_weight_class_name(initial(item_type.w_class))]"
	lines += field("Worn in slots", english_list(get_slot_names(initial(item_type.slot_flags)), nothing_text = ""))
	lines += field("Armour", get_armour_text(UNLINT(initial(item_type.armor_type))))
	lines += field("Tool behaviour", initial(item_type.tool_behaviour))
	lines += field("Sharpness", get_sharpness_name(initial(item_type.sharpness)))
	var/list/verbs = initial(item_type.attack_verb_simple)
	if(islist(verbs) && length(verbs))
		lines += field("Attack verbs", join_capped(verbs))
	return lines

/// Returns the lines get_game_data shows for a machine.
/datum/ai_api_game_describer/proc/describe_machine(path)
	var/obj/machinery/machine_type = path
	var/list/lines = list(description_line(AI_API_GAME_CATEGORY_MACHINE, path))
	var/circuit_type = initial(machine_type.circuit)
	if(ispath(circuit_type, /obj/item/circuitboard))
		var/obj/item/circuitboard/board_type = circuit_type
		lines += field("Circuit board", initial(board_type.name))
	lines += field("Access required", get_access_text(machine_type))
	lines += "Density: [initial(machine_type.density) ? "solid" : "passable"], anchored: [initial(machine_type.anchored) ? "yes" : "no"]"
	lines += "AI can interact: [can_silicon_interact(initial(machine_type.interaction_flags_machine)) ? "yes, through its interface when it has power and the AI can see it" : "no"]"
	return lines

/// Returns the lines get_game_data shows for a structure.
/datum/ai_api_game_describer/proc/describe_structure(path)
	var/obj/structure/structure_type = path
	var/list/lines = list(description_line(AI_API_GAME_CATEGORY_STRUCTURE, path))
	lines += "Density: [initial(structure_type.density) ? "solid" : "passable"], anchored: [initial(structure_type.anchored) ? "yes" : "no"]"
	return lines

/// Returns the lines get_game_data shows for a living mob.
/datum/ai_api_game_describer/proc/describe_mob(path)
	var/mob/living/mob_type = path
	var/list/lines = list(description_line(AI_API_GAME_CATEGORY_MOB, path))
	lines += "Max health: [initial(mob_type.maxHealth)]"
	return lines

/// Returns TRUE if machines with these interaction flags let silicons use them.
/datum/ai_api_game_describer/proc/can_silicon_interact(flags)
	return (flags & (INTERACT_MACHINE_ALLOW_SILICON | INTERACT_MACHINE_REQUIRES_SILICON)) != 0

/// Returns the names of the accesses an object needs, from its list or its text form.
/datum/ai_api_game_describer/proc/get_access_text(obj/object_type)
	var/list/access_list = initial(object_type.req_access)
	if(!islist(access_list) || !length(access_list))
		access_list = list()
		for(var/access_text in splittext(initial(object_type.req_access_txt), ";"))
			var/access_number = text2num(access_text)
			if(access_number)
				access_list += access_number
	if(!length(access_list))
		return ""
	return get_access_desc(access_list)

/// Returns the size name for a w_class value.
/datum/ai_api_game_describer/proc/get_weight_class_name(w_class)
	var/static/list/names = list(
		"[WEIGHT_CLASS_TINY]" = "tiny",
		"[WEIGHT_CLASS_SMALL]" = "small",
		"[WEIGHT_CLASS_NORMAL]" = "normal",
		"[WEIGHT_CLASS_MEDIUM]" = "medium",
		"[WEIGHT_CLASS_LARGE]" = "large",
		"[WEIGHT_CLASS_BULKY]" = "bulky",
		"[WEIGHT_CLASS_HUGE]" = "huge",
		"[WEIGHT_CLASS_GIGANTIC]" = "gigantic",
	)
	return names["[w_class]"] || "unknown ([w_class])"

/// Returns the names of the slots a slot_flags value allows.
/datum/ai_api_game_describer/proc/get_slot_names(slot_flags)
	var/static/list/slots = list(
		"outer clothing" = ITEM_SLOT_OCLOTHING,
		"uniform" = ITEM_SLOT_ICLOTHING,
		"gloves" = ITEM_SLOT_GLOVES,
		"eyes" = ITEM_SLOT_EYES,
		"ears" = ITEM_SLOT_EARS,
		"mask" = ITEM_SLOT_MASK,
		"head" = ITEM_SLOT_HEAD,
		"shoes" = ITEM_SLOT_FEET,
		"id" = ITEM_SLOT_ID,
		"belt" = ITEM_SLOT_BELT,
		"back" = ITEM_SLOT_BACK,
		"neck" = ITEM_SLOT_NECK,
		"suit storage" = ITEM_SLOT_SUITSTORE,
		"pockets" = ITEM_SLOT_POCKETS,
	)
	var/list/names = list()
	for(var/slot_name in slots)
		if(slot_flags & slots[slot_name])
			names += slot_name
	return names

/// Returns the name of a sharpness value, or nothing for blunt items.
/datum/ai_api_game_describer/proc/get_sharpness_name(sharpness)
	switch(sharpness)
		if(SHARP)
			return "sharp"
		if(SHARP_DISMEMBER)
			return "sharp, can dismember disabled limbs"
		if(SHARP_DISMEMBER_EASY)
			return "very sharp, can dismember easily"
	return null

/// Returns the non-zero armour ratings of an armour type, such as "melee 20, bullet 10".
/datum/ai_api_game_describer/proc/get_armour_text(armor_type)
	var/datum/armor/armor = GLOB.armor_by_type[armor_type]
	if(!armor)
		return ""
	var/list/ratings = armor.get_rating_list()
	var/list/parts = list()
	for(var/rating in ratings)
		if(ratings[rating])
			parts += "[rating] [ratings[rating]]"
	return jointext(parts, ", ")
