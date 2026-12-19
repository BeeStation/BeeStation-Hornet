/**
 * What the generated interface registry says about the tgui interfaces.
 *
 * The registry (strings/ai_api/ui_registry.json) is made by tools/ai_api_registry/generate_registry.py. It only
 * tells the model which actions exist and which params they read: ui_data does not say. Entries are looked up
 * by the object's own type, as a string, and are never turned into types.
 */
GLOBAL_DATUM_INIT(ai_api_ui_registry, /datum/ai_api_ui_registry, new)
GLOBAL_PROTECT(ai_api_ui_registry)

/datum/ai_api_ui_registry
	/// Registry entries by type path text, as decoded from the file.
	var/list/types = list()
	/// TRUE once the file was read.
	var/loaded = FALSE

/datum/ai_api_ui_registry/New()
	. = ..()
	load()

/// Reads the registry file. Returns TRUE if it was usable.
/datum/ai_api_ui_registry/proc/load()
	if(!fexists(AI_API_UI_REGISTRY_FILE))
		return FALSE
	var/list/document = json_decode(file2text(AI_API_UI_REGISTRY_FILE))
	if(!islist(document) || !islist(document["types"]))
		return FALSE
	types = document["types"]
	loaded = TRUE
	return TRUE

/// Returns what is known about the interface of target: the entries of its type and every parent type, merged. Never null.
/datum/ai_api_ui_registry/proc/get_info(datum/target)
	RETURN_TYPE(/datum/ai_api_ui_info)
	var/datum/ai_api_ui_info/info = new
	if(!target)
		return info
	var/datum/current_type = target.type
	for(var/depth in 1 to AI_API_UI_MAX_TYPE_DEPTH)
		if(!current_type || current_type == /datum)
			break
		info.add_entry(target, types["[current_type]"])
		current_type = current_type::parent_type
	merge_hosted_programs(target, info)
	return info

/// A modular computer forwards ui_act to its active program, so the program's actions are available too.
/datum/ai_api_ui_registry/proc/merge_hosted_programs(datum/target, datum/ai_api_ui_info/info)
	if(!istype(target, /obj/item/modular_computer))
		return
	var/obj/item/modular_computer/computer = target
	if(!computer.active_program)
		return
	var/datum/current_type = computer.active_program.type
	for(var/depth in 1 to AI_API_UI_MAX_TYPE_DEPTH)
		if(!current_type || current_type == /datum)
			return
		info.add_entry(computer.active_program, types["[current_type]"], FALSE)
		current_type = current_type::parent_type

/**
 * The registry's knowledge about one object, merged over its type chain.
 */
/datum/ai_api_ui_info
	/// Interface name, or null if unknown.
	var/interface
	/// Param keys of each action, as an assoc list of action to list of keys.
	var/list/actions = list()
	/// Actions that read params dynamically, so any well-formed key may be given. Assoc list of action to TRUE.
	var/list/dynamic_actions = list()
	/// TRUE if the entry belongs to an admin module or admin-only state. Such interfaces are never offered.
	var/restricted = FALSE

/// Merges a registry entry. owner is the object the entry's interface variable is read from. Entries of a hosted program keep the host's interface name.
/datum/ai_api_ui_info/proc/add_entry(datum/owner, list/entry, take_interface = TRUE)
	if(!islist(entry))
		return
	if(entry["restricted"])
		restricted = TRUE
	if(take_interface && !interface)
		interface = resolve_interface(owner, entry)
	var/list/entry_actions = entry["actions"]
	if(islist(entry_actions))
		for(var/action in entry_actions)
			merge_action(action, entry_actions[action])
	var/list/entry_dynamic = entry["dynamic_actions"]
	if(islist(entry_dynamic))
		for(var/action in entry_dynamic)
			dynamic_actions[action] = TRUE

/// Adds an action and its keys.
/datum/ai_api_ui_info/proc/merge_action(action, list/keys)
	if(!istext(action))
		return
	var/list/known = actions[action] || list()
	if(islist(keys))
		for(var/key in keys)
			if(istext(key))
				known |= key
	actions[action] = known

/// Returns the interface name of an entry, reading the object's own name variable when the code names it through a variable.
/datum/ai_api_ui_info/proc/resolve_interface(datum/owner, list/entry)
	if(istext(entry["interface"]))
		return entry["interface"]
	var/variable = entry["interface_var"]
	if(!istext(variable) || !(variable in list("ui_name", "tgui_id")))
		return null
	if(!(variable in owner.vars))
		return null
	var/value = owner.vars[variable]
	return istext(value) ? value : null

/// Returns TRUE if the registry knows at least one action of the object.
/datum/ai_api_ui_info/proc/has_actions()
	return length(actions) > 0

/// Returns the registry's own spelling of the action, or null if it is not an action of the object. The match is exact.
/datum/ai_api_ui_info/proc/find_action(action)
	if(!istext(action))
		return null
	for(var/known in actions)
		if(known == action)
			return known
	return null

/// Returns TRUE if the action reads its params dynamically.
/datum/ai_api_ui_info/proc/is_dynamic(action)
	return !!dynamic_actions[action]
