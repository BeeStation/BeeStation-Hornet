/**
 * Says what an interface action changed, from two flattened reads of the interface data (see /datum/ai_api_ui_pruner/proc/flatten).
 *
 * Top-level fields are listed one by one as "name: before -> after", fields inside lists are only sampled, and an
 * action that is a toggle says which state it left the machine in, so the model never has to guess.
 */
/datum/ai_api_ui_changes
	/// TRUE if the last describe() found any difference.
	var/changed = FALSE
	/// "ON" or "OFF" if the last action flipped a state field, else null.
	var/new_state

/// Returns TRUE for an action name that switches something instead of setting it.
/datum/ai_api_ui_changes/proc/is_toggle_action(action)
	return (action in AI_API_UI_POWER_ACTIONS) || !!findtext(action, AI_API_UI_TOGGLE_WORD)

/// Returns TRUE for a flattened path that names a top-level field, not something inside a list.
/datum/ai_api_ui_changes/proc/is_top_level(path)
	return !findtext(path, ".") && !findtext(path, "\[")

/// Returns the first on/off field of flattened data (one whose value is 0 or 1), or null.
/datum/ai_api_ui_changes/proc/find_state_field(list/flat)
	for(var/field in AI_API_UI_STATE_FIELDS)
		if(flat[field] == AI_API_UI_FLAT_ON || flat[field] == AI_API_UI_FLAT_OFF)
			return field
	return null

/// Returns the value as shown to the model: on/off fields read true or false.
/datum/ai_api_ui_changes/proc/format_value(field, value)
	if(isnull(value))
		return "(none)"
	if((field in AI_API_UI_STATE_FIELDS) && (value == AI_API_UI_FLAT_ON || value == AI_API_UI_FLAT_OFF))
		return value == AI_API_UI_FLAT_ON ? "true" : "false"
	return value

/// Returns "path: before -> after" for one changed path.
/datum/ai_api_ui_changes/proc/describe_path(path, list/before, list/after)
	return "[path]: [format_value(path, before[path])] -> [format_value(path, after[path])]"

/// Returns the lines that say what changed between the two reads, and sets changed and new_state.
/datum/ai_api_ui_changes/proc/describe(action, list/before, list/after)
	RETURN_TYPE(/list)
	var/list/top = list()
	var/list/nested = list()
	for(var/path in assoc_to_keys(after) | assoc_to_keys(before))
		if(before[path] == after[path])
			continue
		if(is_top_level(path))
			top += describe_path(path, before, after)
		else
			nested += describe_path(path, before, after)
	changed = length(top) || length(nested)
	new_state = null
	var/list/lines = list()
	if(!changed)
		lines += AI_API_UI_NO_CHANGE_TEXT
	if(length(top))
		lines += "Changed: [limited(top, AI_API_UI_MAX_REPORTED_FIELDS).Join("; ")]"
	if(length(nested))
		lines += "Also changed inside lists: [limited(nested, AI_API_UI_MAX_NESTED_SHOWN).Join("; ")]"
	if(is_toggle_action(action))
		lines += describe_toggle(action, before, after)
	return lines

/// Returns the first max entries of a list, with a last entry that counts the rest.
/datum/ai_api_ui_changes/proc/limited(list/entries, max)
	RETURN_TYPE(/list)
	if(length(entries) <= max)
		return entries
	var/list/shown = entries.Copy(1, max + 1)
	shown += "...and [length(entries) - max] more"
	return shown

/// Returns the line that says which state a toggle left the machine in, and sets new_state.
/datum/ai_api_ui_changes/proc/describe_toggle(action, list/before, list/after)
	var/field = find_state_field(after)
	if(!field || before[field] == after[field])
		return "[action] toggles, but no on/off value of the interface flipped: the machine may be unpowered, blocked or already in the state it can reach. Read open_interface before pressing it again."
	new_state = after[field] == AI_API_UI_FLAT_ON ? "ON" : "OFF"
	return "[action] toggles: it is now [new_state] ([field]). Pressing it again switches it back."
