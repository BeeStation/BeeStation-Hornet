/**
 * Returns the cyborg's module items as one line of text: the equipped items first, then the rest, by name.
 *
 * Items with the same name are counted ("x2"). Names are cut to name_length, which keeps them a prefix of the real
 * name, so they still select the item. At most max_entries entries are named; the rest are counted.
 */
/proc/ai_api_cyborg_module_items_text(mob/living/silicon/robot/borg, name_length, max_entries)
	if(!borg.model || !length(borg.model.modules))
		return "none"
	var/list/ordered = list()
	for(var/obj/item/held in borg.held_items)
		ordered += held
	ordered |= borg.model.modules
	var/list/counts = list()
	for(var/obj/item/item in ordered)
		var/entry = ai_api_cyborg_describe_module_item(borg, item, name_length)
		counts[entry] = (counts[entry] || 0) + 1
	var/list/entries = list()
	for(var/entry in counts)
		if(length(entries) >= max_entries)
			break
		entries += counts[entry] > 1 ? "[entry] x[counts[entry]]" : entry
	var/more = length(counts) - length(entries)
	return "[english_list(entries)][more > 0 ? " and [more] more" : ""]"

/// Returns the item's name as text the model can type back: without the \proper and \improper markers some names carry, and cut to length.
/proc/ai_api_cyborg_item_name(obj/item/item, length)
	return strip_html_simple(format_text(item.name), length)

/// Returns the item's short name with whether the cyborg holds it, and what a storage apparatus has in its grip.
/proc/ai_api_cyborg_describe_module_item(mob/living/silicon/robot/borg, obj/item/item, name_length)
	var/entry = ai_api_cyborg_item_name(item, name_length)
	if(istype(item, /obj/item/borg/apparatus))
		var/obj/item/borg/apparatus/apparatus = item
		entry = "[entry] ([apparatus.stored ? "holding [strip_html_simple(apparatus.stored.name, AI_API_CYBORG_HELD_NAME_LENGTH)]" : "empty"])"
	if(item == borg.module_active)
		return "[entry] (active)"
	if(borg.held_items.Find(item))
		return "[entry] (held)"
	return entry

/// Returns the text without the marks the item line adds: "(active)", "(held)", "(holding ...)", "(empty)" and "xN".
/proc/ai_api_cyborg_strip_item_marks(text)
	var/static/regex/mark_pattern = regex(@"\s*\((active|held|empty|holding [^)]*)\)\s*$", "i")
	var/static/regex/count_pattern = regex(@"\s+x\d+\s*$", "i")
	var/stripped = trim(text)
	stripped = mark_pattern.Replace(stripped, "")
	return trim(count_pattern.Replace(stripped, ""))

/// Takes the item from the module into a hand and makes it the active one, putting an item back if all slots are taken. Returns TRUE if it ends up active.
/proc/ai_api_cyborg_equip_and_select(mob/living/silicon/robot/borg, obj/item/item)
	if(!borg.activated(item))
		ai_api_cyborg_make_slot_room(borg)
		if(!borg.activate_module(item))
			return FALSE
	borg.select_module(borg.held_items.Find(item))
	return borg.module_active == item

/// Puts the first inactive item back in the module if every slot is taken.
/proc/ai_api_cyborg_make_slot_room(mob/living/silicon/robot/borg)
	for(var/slot in 1 to AI_API_BORG_SLOT_COUNT)
		if(!borg.held_items[slot])
			return
	for(var/slot in 1 to AI_API_BORG_SLOT_COUNT)
		var/obj/item/held = borg.held_items[slot]
		if(held != borg.module_active)
			borg.uneq_module(held)
			return

/// Returns list(item, name) for the module item the query names, or an error result. Check with istype(, /datum/ai_api_tool_result).
/datum/ai_api_tool/borg_action/proc/resolve_module_item(mob/living/silicon/robot/borg, query)
	if(!borg.model)
		return error("You have no module yet, so you have no items. Choose a module first if you can.")
	var/clean_query = strip_html_simple(ai_api_cyborg_strip_item_marks(query), AI_API_BORG_MAX_QUERY_LENGTH)
	var/list/module_items = label_module_items(borg)
	var/list/matches = find_matches(assoc_to_keys(module_items), clean_query)
	if(!length(matches))
		return error("Your module has no item called \"[clean_query]\". Your items: [describe_candidates(assoc_to_keys(module_items), AI_API_BORG_MAX_SUGGESTIONS)]. Use cyborg_status for the full list.")
	if(length(matches) > 1)
		return error("\"[clean_query]\" matches several items: [describe_candidates(matches)]. Repeat it with the full item name.")
	return list(module_items[matches[1]], matches[1])

/// Returns an assoc list of unique name to item for the cyborg's module items, named as ai_api_cyborg_item_name() shows them.
/datum/ai_api_tool/borg_action/proc/label_module_items(mob/living/silicon/robot/borg)
	var/list/labelled = list()
	for(var/obj/item/item as anything in borg.model.modules)
		var/base_name = ai_api_cyborg_item_name(item, AI_API_BORG_MAX_QUERY_LENGTH)
		var/label = base_name
		var/suffix = 1
		while(labelled[label])
			suffix++
			label = "[base_name] ([suffix])"
		labelled[label] = item
	return labelled
