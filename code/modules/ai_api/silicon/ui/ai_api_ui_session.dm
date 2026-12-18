/**
 * What one brain has open in the interface tools.
 *
 * The model never sees or sends a game ref. Every ref the interface's data shows as a whole value is turned into the
 * brain's handle ("#12") for that thing, and a handle in params is turned back into the ref, but only if the open
 * interface showed that ref. The session also limits how fast actions run.
 */
/datum/ai_api_ui_session
	/// The interface's object. Weak, so the session never keeps it alive.
	var/datum/weakref/target_ref
	/// Refs seen in the interface's data. Assoc list of ref text to TRUE.
	var/list/known_refs = list()
	/// The brain's handles, where the things the data's refs point to are kept. Set by the tools before they use the session.
	var/datum/ai_api_handle_table/handles
	/// Handle ids by the ref text of a thing the data showed. Assoc list of ref text to handle id.
	var/list/handle_by_ref = list()
	/// Handle ids of the things the data showed, in the order they were first seen.
	var/list/shown_handles = list()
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
	handle_by_ref = list()
	shown_handles = list()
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

/// Remembers every ref in a text, and gives a thing that the whole text is a ref of a handle.
/datum/ai_api_ui_session/proc/note_refs_in_text(text)
	if(!might_hold_ref(text) || length(known_refs) >= AI_API_UI_MAX_TRACKED_REFS)
		return
	var/regex/ref_regex = get_ref_regex()
	var/position = ref_regex.Find(text, 1) // Start at 1: a global regex otherwise resumes where its last search stopped.
	while(position && length(known_refs) < AI_API_UI_MAX_TRACKED_REFS)
		var/ref_text = ref_regex.match
		known_refs[ref_text] = TRUE
		if(ref_text == text)
			issue_handle_for(ref_text)
		position = ref_regex.Find(text, ref_regex.next)

/// Gives the thing a ref points to a handle. The ref is the game's own text from the interface's data, never the model's.
/datum/ai_api_ui_session/proc/issue_handle_for(ref_text)
	if(!handles || handle_by_ref[ref_text] || copytext(ref_text, 1, 4) != "\[0x")
		return
	var/atom/thing = locate(ref_text)
	if(!isatom(thing))
		return
	var/id = handles.issue(thing)
	if(!id)
		return
	handle_by_ref[ref_text] = id
	shown_handles |= id

/// Returns the handle shown in place of a ref the data held as a whole value, or null if it is not one.
/datum/ai_api_ui_session/proc/get_handle_for_ref(text)
	return handle_by_ref[text]

/// Returns TRUE if the text has the look of a game ref or a mob tag. The model must use handles instead.
/datum/ai_api_ui_session/proc/looks_like_ref(text)
	if(!might_hold_ref(text))
		return FALSE
	var/static/regex/loose_ref_regex = regex(@"0x[0-9a-fA-F]{3,}|mob_\d+")
	return !!loose_ref_regex.Find(text)

/// Returns the ref text of the thing a handle names if the open interface showed it, else null.
/datum/ai_api_ui_session/proc/ref_of_handle(id)
	var/atom/thing = handles?.resolve(id)
	if(QDELETED(thing))
		return null
	var/ref_text = REF(thing)
	return known_refs[ref_text] ? ref_text : null

/// Returns the devices the open interface showed, as text for an error: "#4, #5 and #6".
/datum/ai_api_ui_session/proc/describe_shown_handles()
	if(!length(shown_handles))
		return "none: this interface shows no devices"
	var/list/listed = shown_handles.Copy(1, min(length(shown_handles), AI_API_UI_MAX_LISTED_HANDLES) + 1)
	var/more = length(shown_handles) - length(listed)
	return "[english_list(listed)][more > 0 ? " and [more] more" : ""]"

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
