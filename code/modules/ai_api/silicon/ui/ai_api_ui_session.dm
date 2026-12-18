/**
 * What one brain has open in the interface tools.
 *
 * Refs seen in the data of the open interface are the only refs the model may send back in params, so it cannot
 * make an interface locate() an object it was never shown. The session also limits how fast actions run.
 */
/datum/ai_api_ui_session
	/// The interface's object. Weak, so the session never keeps it alive.
	var/datum/weakref/target_ref
	/// Refs seen in the interface's data. Assoc list of ref text to TRUE.
	var/list/known_refs = list()
	/// Flattened data of the last read, for summarising what an action changed.
	var/list/snapshot = list()
	/// world.time of recent actions.
	var/list/action_times = list()

/// Cheap check before running the ref regex: TRUE if the text could hold a \ref string or a mob tag.
/datum/ai_api_ui_session/proc/might_hold_ref(text)
	return findtext(text, "0x") || findtext(text, "mob_")

/// Returns the regex that matches a ref in text. Refs look like [0x2000123].
/datum/ai_api_ui_session/proc/get_ref_regex()
	var/static/regex/ref_regex = regex("\\\[\\w*0x\[0-9a-fA-F]+]|mob_\\d+", "g") // \ref strings, and the tags mobs use as refs. Global, so next advances past each match.
	return ref_regex

/// Makes target the open interface. The remembered refs and snapshot are dropped if it is a different object.
/datum/ai_api_ui_session/proc/open(datum/target)
	if(target_ref?.resolve() == target)
		return
	target_ref = WEAKREF(target)
	known_refs = list()
	snapshot = list()

/// Remembers the refs found in data.
/datum/ai_api_ui_session/proc/note_refs(data)
	var/list/pending = list(data)
	var/visited = 0
	while(length(pending) && visited++ < AI_API_UI_MAX_WALK_NODES)
		var/node = pending[length(pending)]
		pending.Cut(length(pending))
		if(istext(node))
			note_refs_in_text(node)
		else if(islist(node))
			queue_children(node, pending)

/// Adds the entries of a list, and the values of an assoc list, to the walk.
/datum/ai_api_ui_session/proc/queue_children(list/node, list/pending)
	for(var/key in node)
		if(islist(key))
			pending += list(key)
			continue
		if(!istext(key))
			continue
		note_refs_in_text(key)
		var/value = node[key]
		if(!isnull(value))
			pending += list(value)

/// Remembers every ref in a text.
/datum/ai_api_ui_session/proc/note_refs_in_text(text)
	if(!might_hold_ref(text) || length(known_refs) >= AI_API_UI_MAX_TRACKED_REFS)
		return
	var/regex/ref_regex = get_ref_regex()
	var/position = ref_regex.Find(text, 1) // Start at 1: a global regex otherwise resumes where its last search stopped.
	while(position && length(known_refs) < AI_API_UI_MAX_TRACKED_REFS)
		known_refs[ref_regex.match] = TRUE
		position = ref_regex.Find(text, ref_regex.next)

/// Returns TRUE if the text holds a ref that the open interface never showed.
/datum/ai_api_ui_session/proc/has_unknown_ref(text)
	if(!might_hold_ref(text))
		return FALSE
	var/regex/ref_regex = get_ref_regex()
	var/position = ref_regex.Find(text, 1) // Start at 1: a global regex otherwise resumes where its last search stopped.
	while(position)
		if(!known_refs[ref_regex.match])
			return TRUE
		position = ref_regex.Find(text, ref_regex.next)
	return FALSE

/// Returns TRUE if the brain has run too many actions recently. Counts the action if not.
/datum/ai_api_ui_session/proc/is_rate_limited()
	var/oldest_allowed = world.time - AI_API_UI_RATE_WINDOW
	while(length(action_times) && action_times[1] < oldest_allowed)
		action_times.Cut(1, 2)
	if(length(action_times) >= AI_API_UI_MAX_ACTIONS_PER_WINDOW)
		return TRUE
	action_times += world.time
	return FALSE

/// Absolute var path so the brain files do not need editing, on the base brain so a cyborg brain has it too. What this brain has open in the interface tools.
/datum/ai_api_brain/var/datum/ai_api_ui_session/ui_session
