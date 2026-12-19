/**
 * Sets an on/off state directly, so the model says what it wants instead of pressing a toggle blindly.
 *
 * A separate tool rather than a "set" argument of interface_action: the toggle action ("power", "toggle_power") and the
 * state field ("on", "active") differ per machine, and one tool that finds both keeps the choice out of the model's hands.
 * It reads the state first and only presses the toggle when the state is not the wanted one, so it is idempotent.
 */
/datum/ai_api_tool/awareness/interface/interface_set_power
	name = "interface_set_power"
	description = "Set power on/off by name or handle, one machine (target) or many (targets). Idempotent, unlike toggling. Pumps, filters, thermomachines."

/datum/ai_api_tool/awareness/interface/interface_set_power/build_input_schema()
	var/list/properties = list(
		"target" = text_property("Name or handle from list_interfaces.", AI_API_UI_MAX_TARGET_LENGTH),
		"targets" = list("type" = "array", "items" = list("type" = "string"), "maxItems" = AI_API_HANDLE_MAX_BATCH, "description" = "Several names or handles, all set to the same on. Replaces target."),
		"on" = list("type" = "boolean", "description" = "true on, false off."),
	)
	return make_schema(properties, list("on"))

/datum/ai_api_tool/awareness/interface/interface_set_power/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/wanted = get_bool_arg(input, "on")
	if(isnull(wanted))
		return error("[describe_bool_arg_problem(input, "on")] Say true to switch on, false to switch off.")
	if(islist(input["targets"]))
		return set_many(brain, input["targets"], wanted)
	return set_one(brain, input, wanted)

/// Sets each of the targets and reports one line for each, so a whole group of machines is done and checked in one call.
/datum/ai_api_tool/awareness/interface/interface_set_power/proc/set_many(datum/ai_api_brain/brain, list/targets, wanted)
	if(!length(targets))
		return error("targets is empty. List names or handles from list_interfaces, or give a single target.")
	var/list/lines = list()
	for(var/i in 1 to min(length(targets), AI_API_HANDLE_MAX_BATCH))
		var/entry = targets[i]
		if(!istext(entry))
			lines += "(entry [i]): not text. Use a name or a handle such as \"#12\"."
			continue
		var/datum/ai_api_tool_result/result = set_one(brain, list("target" = entry), wanted)
		lines += copytext("[echo_text(entry)]: [result.is_error ? "ERROR " : ""][replacetext(result.text, "\n", "; ")]", 1, AI_API_HANDLE_MAX_LINE_LENGTH + 1)
	if(length(targets) > AI_API_HANDLE_MAX_BATCH)
		lines += "...[length(targets) - AI_API_HANDLE_MAX_BATCH] more were not done: at most [AI_API_HANDLE_MAX_BATCH] per call."
	return success(lines.Join("\n"))

/// Sets the one machine the input's target names, and returns the result.
/datum/ai_api_tool/awareness/interface/interface_set_power/proc/set_one(datum/ai_api_brain/brain, list/input, wanted)
	var/list/resolved = resolve(brain, input)
	if(resolved[3])
		return error(resolved[3])
	var/mob/living/silicon/viewer = resolved[1]
	var/datum/target = resolved[2]
	var/datum/ai_api_ui_info/info = GLOB.ai_api_ui_registry.get_info(target)
	var/action = find_power_action(info)
	if(!action)
		return error("[target] has no power action. Call open_interface to see its actions, and use interface_action for what it offers.")
	var/datum/ai_api_ui_session/session = get_session(brain)
	session.open(target)
	var/list/read = GLOB.ai_api_ui_bridge.read_data(viewer, target)
	if(read)
		session.note_refs(read["data"])
	var/list/flat = read ? flatten_data(read["data"], session) : null
	var/datum/ai_api_ui_changes/changes = new
	var/field = flat ? changes.find_state_field(flat) : null
	if(!field)
		return error("Cannot tell whether [target] is on: its data has no on/off value. Call open_interface and use interface_action if it offers an action for it.")
	var/word = wanted ? "ON" : "OFF"
	if(already_in_state(flat, field, wanted))
		return success("[target] is already [word]; nothing was done.")
	if(session.is_rate_limited())
		return error("You are acting too fast: at most [AI_API_UI_MAX_ACTIONS_PER_WINDOW] interface actions per short window. Wait a few seconds, then retry.")
	session.snapshot = flat
	return perform_action(viewer, target, action, list(), session)

/// Returns the first power action the interface has, or null.
/datum/ai_api_tool/awareness/interface/interface_set_power/proc/find_power_action(datum/ai_api_ui_info/info)
	for(var/action in AI_API_UI_POWER_ACTIONS)
		if(info.find_action(action))
			return action
	return null

/// Returns TRUE if the flattened data already has the state field in the wanted state, so nothing needs pressing.
/datum/ai_api_tool/awareness/interface/interface_set_power/proc/already_in_state(list/flat, field, wanted)
	return (flat[field] == AI_API_UI_FLAT_ON) == !!wanted
