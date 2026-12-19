/**
 * Finds the thing a combat search tool is about: coordinates, something the cyborg sees, or a creature the connected
 * AI knows by #handle that its cameras show. Everything comes from names, handles and numbers, never from refs.
 */

/// Returns list(turf, label, atom or null) for the named target, or an error result. Check with istype(, /datum/ai_api_tool_result).
/datum/ai_api_tool/borg_action/proc/resolve_combat_target(mob/living/silicon/robot/borg, list/input, key, missing_text)
	var/query = get_text_arg(input, key, AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, key, AI_API_BORG_MAX_QUERY_LENGTH)] [missing_text] Give a #handle, a name you can see, or coordinates \"x,y\".")
	var/turf/at_coordinates = ai_api_parse_coords(query, borg.z)
	if(at_coordinates)
		return list(at_coordinates, "the tile [ai_api_coord_text(at_coordinates)]", null)
	var/list/seen = resolve_visible(borg, query)
	if(!istype(seen, /datum/ai_api_tool_result))
		return list(get_turf(seen[1]), seen[2], seen[1])
	var/mob/known = find_camera_target(borg, query)
	if(known)
		return list(get_turf(known), "[strip_html_simple(known.name, AI_API_BORG_MAX_QUERY_LENGTH)] [ai_api_coord_text(known)]", known)
	return seen

/// Returns the creature the connected AI's #handle names if the AI's cameras show it on the cyborg's level, or null.
/datum/ai_api_tool/borg_action/proc/find_camera_target(mob/living/silicon/robot/borg, query)
	if(!isAI(borg.connected_ai))
		return null
	var/found = lookup_handle(borg.connected_ai, query)
	if(!ismob(found))
		return null
	var/mob/known = found
	if(QDELETED(known))
		return null
	var/turf/spot = get_turf(known)
	if(!spot || spot.z != borg.z || !ai_api_turf_covered(spot))
		return null
	return known

/// Returns the creature to test walking routes with: the target if it is one, else the cyborg.
/datum/ai_api_tool/borg_action/proc/get_route_mover(mob/living/silicon/robot/borg, atom/target)
	return ismob(target) ? target : borg

/**
 * Returns a short text of the weapons in the cyborg's module, like "laser gun (lethal), energy sword, flash", or "none".
 * Used by cyborg_status so the model knows what it can fight with.
 */
/proc/ai_api_cyborg_describe_weapons(mob/living/silicon/robot/borg)
	var/list/labels = list()
	for(var/obj/item/item as anything in borg.model?.modules)
		var/label = ai_api_cyborg_weapon_label(item)
		if(label)
			labels += label
	return length(labels) ? english_list(labels) : "none"

/// Returns what a module item is as a weapon, or null if it is not one.
/proc/ai_api_cyborg_weapon_label(obj/item/item)
	var/item_name = strip_html_simple(item.name, AI_API_BORG_MAX_QUERY_LENGTH)
	if(istype(item, /obj/item/gun/energy))
		return "[item_name] ([ai_api_cyborg_gun_modes(item)])"
	if(istype(item, /obj/item/melee/energy))
		return "[item_name] (melee; switch on with cyborg_use_tool_self)"
	if(istype(item, /obj/item/borg/stun))
		return "[item_name] (melee stun)"
	if(istype(item, /obj/item/melee/baton))
		return "[item_name] (melee stun)"
	if(istype(item, /obj/item/assembly/flash))
		return "[item_name] (flash)"
	return null

/// Returns the firing modes of an energy gun as text, like "stun or lethal".
/proc/ai_api_cyborg_gun_modes(obj/item/gun/energy/gun)
	var/list/modes = list()
	for(var/obj/item/ammo_casing/energy/casing in gun.ammo_type)
		var/obj/projectile/shot = casing.projectile_type
		modes |= (ispath(shot) && initial(shot.damage_type) == STAMINA) ? "stun" : "lethal"
	return length(modes) ? jointext(modes, " or ") : "ranged"
