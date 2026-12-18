// item_carried: wake when someone you can see holds a kind of item. Item kinds are a fixed list in code.

/// Returns the item kinds the model may name, as an assoc list of the name to the types it covers.
/proc/ai_api_watch_item_kinds()
	var/static/list/kinds = list(
		"intellicard" = list(/obj/item/aicard),
		"law_module" = list(/obj/item/ai_module),
		"upload_board" = list(/obj/item/circuitboard/computer/aiupload, /obj/item/circuitboard/computer/borgupload),
		"emag" = list(/obj/item/card/emag),
		"gun" = list(/obj/item/gun),
		"baton" = list(/obj/item/melee/baton),
		"energy_sword" = list(/obj/item/melee/energy/sword),
	)
	return kinds

/// Fires when a creature in sight holds an item of a kind in its hands, once for each time they pick it up.
/datum/ai_api_watch/item_carried
	kind_name = "item_carried"
	help = "item = intellicard, law_module, upload_board, emag, gun, baton or energy_sword; target = one person (optional, default anyone you can see). An event when they hold one."
	repeating = TRUE
	check_every = AI_API_WATCH_QUICK_TICKS
	/// The types that count.
	var/list/item_types
	/// Creatures that held one at the last check, by reference text, so each pick-up is reported once.
	var/list/holders = list()

/datum/ai_api_watch/item_carried/setup(datum/ai_api_tool/watch/tool, list/input)
	var/list/kinds = ai_api_watch_item_kinds()
	var/item = tool.get_choice_arg(input, "item", assoc_to_keys(kinds))
	if(!item)
		return "item is missing or unknown. Use one of: [english_list(assoc_to_keys(kinds))]."
	item_types = kinds[item]
	label = item
	var/query = tool.get_text_arg(input, "target", AI_API_WATCH_MAX_TARGET_LENGTH)
	if(!query)
		return null
	var/found = find_person(tool, query)
	if(istext(found))
		return found
	label = "[item] held by [label_for(query, found)]"
	set_target(found)
	return null

/datum/ai_api_watch/item_carried/check()
	var/viewer = get_viewer()
	var/list/now = list()
	var/list/reports = list()
	for(var/mob/living/candidate as anything in (target ? list(target) : GLOB.mob_living_list))
		if(candidate == viewer || !(ishuman(candidate) || iscyborg(candidate)))
			continue
		var/obj/item/held = find_held(candidate)
		if(!held || !can_see(candidate))
			continue
		var/key = REF(candidate)
		now[key] = TRUE
		if(!holders[key] && length(reports) < AI_API_WATCH_MAX_REPORTED)
			reports += "[name_of(candidate)] holds [get_brain().escape_untrusted_text(held.name, AI_API_WATCH_MAX_NAME_LENGTH)] in [place_of(candidate)]"
	holders = now
	if(length(reports))
		fire(reports.Join("; "))

/// Returns the first thing in the creature's hands that is one of the item types, or null.
/datum/ai_api_watch/item_carried/proc/find_held(mob/living/candidate)
	for(var/obj/item/held in candidate.held_items)
		if(is_type_in_list(held, item_types))
			return held
	return null
