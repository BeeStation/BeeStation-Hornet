/// Shown in place of a value that is not plain data.
#define AI_API_UI_OBJECT_PLACEHOLDER "(object)"
/// Shown in place of image data.
#define AI_API_UI_IMAGE_PLACEHOLDER "(image)"

/**
 * Cuts ui_data down to what the model needs: no icons, no image data, no markup, bounded depth, list length and size.
 * A value that is a game ref is shown as the handle the session gave its thing, so the model never sees a ref.
 *
 * Text in ui_data can come from players, so the result is untrusted text for the model.
 */
/datum/ai_api_ui_pruner
	/// The session that knows the handle of each ref the data showed. Without one, refs are shown as they are.
	var/datum/ai_api_ui_session/session
	/// TRUE if the last render left something out.
	var/truncated = FALSE
	/// The pruned structure of the last render.
	var/list/last_structure
	/// Deepest nesting kept in the current pass.
	var/depth_limit = AI_API_UI_PRUNE_DEPTH
	/// Most list entries kept in the current pass.
	var/list_limit = AI_API_UI_PRUNE_LIST
	/// Most keys kept per assoc list in the current pass.
	var/key_limit = AI_API_UI_PRUNE_KEYS
	/// Longest text value kept in the current pass.
	var/text_limit = AI_API_UI_PRUNE_TEXT

/// Returns data as compact JSON text of at most max_chars characters, halving the limits until it fits. Sets truncated.
/datum/ai_api_ui_pruner/proc/render(list/data, max_chars)
	var/depth = AI_API_UI_PRUNE_DEPTH
	var/list_cap = AI_API_UI_PRUNE_LIST
	var/text = ""
	for(var/attempt in 0 to AI_API_UI_PRUNE_RETRIES)
		truncated = FALSE
		depth_limit = max(depth, 2)
		list_limit = max(list_cap, 2)
		last_structure = prune_value(data, 1)
		text = json_encode(last_structure)
		if(length(text) <= max_chars)
			return text
		depth--
		list_cap = round(list_cap / 2)
	truncated = TRUE
	return "[copytext(text, 1, max_chars + 1)]...(cut)"

/// Returns the pruned copy of a value.
/datum/ai_api_ui_pruner/proc/prune_value(value, depth)
	if(isnull(value) || isnum(value))
		return value
	if(istext(value))
		return prune_text(value)
	if(!islist(value))
		return AI_API_UI_OBJECT_PLACEHOLDER
	var/list/source = value
	if(depth > depth_limit)
		truncated = TRUE
		return "([length(source)] entries)"
	if(is_assoc(source))
		return prune_assoc(source, depth)
	return prune_list(source, depth)

/// Returns TRUE if the list is keyed by text.
/datum/ai_api_ui_pruner/proc/is_assoc(list/source)
	for(var/i in 1 to min(length(source), 5))
		var/key = source[i]
		if(istext(key) && !isnull(source[key]))
			return TRUE
	return FALSE

/// Prunes an assoc list.
/datum/ai_api_ui_pruner/proc/prune_assoc(list/source, depth)
	var/list/result = list()
	var/kept = 0
	for(var/key in source)
		if(is_dropped_key(key))
			continue
		if(kept >= key_limit)
			truncated = TRUE
			break
		kept++
		result["[key]"] = prune_value(source[key], depth + 1)
	return result

/// Prunes a plain list.
/datum/ai_api_ui_pruner/proc/prune_list(list/source, depth)
	var/list/result = list()
	for(var/i in 1 to min(length(source), list_limit))
		result += list(prune_value(source[i], depth + 1))
	if(length(source) > list_limit)
		truncated = TRUE
		result += "...+[length(source) - list_limit] more"
	return result

/// Returns TRUE for keys that hold pictures, which the model cannot use.
/datum/ai_api_ui_pruner/proc/is_dropped_key(key)
	var/static/list/dropped_words = list("icon", "sprite", "image", "img", "base64", "asset")
	var/lowered = LOWER_TEXT("[key]")
	for(var/word in dropped_words)
		if(findtext(lowered, word))
			return TRUE
	return FALSE

/// Returns the text without markup, image data or excess length.
/datum/ai_api_ui_pruner/proc/prune_text(text)
	var/static/regex/tag_regex = regex("<\[^>]*>", "g")
	var/handle = session?.get_handle_for_ref(text)
	if(handle)
		return handle
	if(findtext(text, "base64") || copytext(text, 1, 6) == "data:")
		return AI_API_UI_IMAGE_PLACEHOLDER
	text = tag_regex.Replace(text, "")
	if(length(text) > text_limit)
		truncated = TRUE
		return "[copytext(text, 1, text_limit + 1)]..."
	return text

/// Returns the data as "path = value" lines, with far looser limits than render(), for saving as a reference.
/datum/ai_api_ui_pruner/proc/render_lines(list/data)
	set_full_limits()
	var/list/lines = list()
	add_lines(prune_value(data, 1), "", lines)
	return lines

/// Sets the loose limits used for saved references and for comparing two reads whole.
/datum/ai_api_ui_pruner/proc/set_full_limits()
	truncated = FALSE
	depth_limit = AI_API_UI_FULL_DEPTH
	list_limit = AI_API_UI_FULL_LIST
	key_limit = AI_API_UI_FULL_KEYS
	text_limit = AI_API_UI_FULL_TEXT

/// Returns the data flattened with the loose limits, so a change anywhere in a large interface shows, not only in the part a preview of it shows.
/datum/ai_api_ui_pruner/proc/flatten_whole(list/data)
	set_full_limits()
	return flatten(prune_value(data, 1))

/// Adds one "path = value" line per leaf of the value, up to the reference line cap.
/datum/ai_api_ui_pruner/proc/add_lines(value, path, list/lines)
	if(length(lines) >= AI_API_REFERENCE_MAX_LINES)
		truncated = TRUE
		return
	if(!islist(value))
		lines += "[path || "value"] = [value]"
		return
	var/list/source = value
	if(is_assoc(source))
		for(var/key in source)
			add_lines(source[key], path ? "[path].[key]" : "[key]", lines)
		return
	for(var/i in 1 to length(source))
		add_lines(source[i], "[path]\[[i]]", lines)

/// Returns the pruned structure as an assoc list of path to short value text, for comparing two reads. Capped.
/datum/ai_api_ui_pruner/proc/flatten(structure)
	var/list/leaves = list()
	flatten_into(structure, "", leaves)
	return leaves

/// Adds the leaves of a value to the list.
/datum/ai_api_ui_pruner/proc/flatten_into(value, path, list/leaves)
	if(length(leaves) >= AI_API_UI_MAX_SNAPSHOT_LEAVES)
		return
	if(!islist(value))
		leaves[path || "value"] = copytext("[value]", 1, AI_API_UI_DIFF_VALUE_LENGTH + 1)
		return
	var/list/source = value
	if(is_assoc(source))
		for(var/key in source)
			flatten_into(source[key], path ? "[path].[key]" : "[key]", leaves)
		return
	var/list/used_labels = list()
	for(var/i in 1 to length(source))
		flatten_into(source[i], "[path]\[[entry_label(source[i], i, used_labels)]]", leaves)

/// Returns what names a list entry in a changed path: its handle, gas id or name if it has one that no earlier entry took, else its number.
/datum/ai_api_ui_pruner/proc/entry_label(entry, index, list/used_labels)
	if(!islist(entry) || !is_assoc(entry))
		return index
	var/list/fields = entry
	for(var/key in AI_API_UI_ENTRY_LABEL_KEYS)
		var/label = fields[key]
		if(!istext(label) || !length(label))
			continue
		label = copytext(label, 1, AI_API_UI_MAX_ENTRY_LABEL + 1)
		if(used_labels[label])
			continue
		used_labels[label] = TRUE
		return label
	return index

/// Returns the lines that describe what changed between two flatten() results. Capped.
/datum/ai_api_ui_pruner/proc/diff(list/before, list/after)
	var/list/changes = list()
	for(var/path in after)
		if(before[path] != after[path])
			changes += "[path]: [isnull(before[path]) ? "(new)" : before[path]] -> [after[path]]"
	for(var/path in before)
		if(isnull(after[path]))
			changes += "[path]: removed"
	var/list/lines = list()
	for(var/i in 1 to min(length(changes), AI_API_UI_MAX_DIFF_LINES))
		lines += changes[i]
	if(length(changes) > length(lines))
		lines += "...and [length(changes) - length(lines)] more changes."
	return lines

#undef AI_API_UI_OBJECT_PLACEHOLDER
#undef AI_API_UI_IMAGE_PLACEHOLDER
