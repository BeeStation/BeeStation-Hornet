/**
 * The handles of one brain: short ids such as "#12" for the things its tools showed it.
 *
 * A handle is only a key into this table. The table holds weak references, so it never keeps a thing alive, and the model's
 * text is only ever looked up in it. No game reference text is shown to or accepted from the model, and nothing is located by text.
 */
/datum/ai_api_handle_table
	/// Assoc list of handle id ("#12") to weak reference, oldest first.
	var/list/targets = list()
	/// Assoc list of the game's own key for a thing to its handle id, so the same thing keeps its id. Never shown to the model.
	var/list/ids_by_key = list()
	/// Assoc list of handle id to the game's own key of its thing, to drop the entry when it is evicted.
	var/list/keys_by_id = list()
	/// Number of the next handle.
	var/next_number = 1

/// Returns the handle id of the thing, such as "#12", making one if it has none. Returns null for something that is deleted.
/datum/ai_api_handle_table/proc/issue(atom/thing)
	if(QDELETED(thing))
		return null
	var/key = REF(thing)
	var/id = ids_by_key[key]
	if(id)
		if(resolve(id) == thing)
			return id
		forget(id)
	while(length(targets) >= AI_API_HANDLE_MAX_STORED)
		forget(targets[1])
	id = "[AI_API_HANDLE_PREFIX][next_number++]"
	targets[id] = WEAKREF(thing)
	ids_by_key[key] = id
	keys_by_id[id] = key
	return id

/// Returns the live thing the handle names, or null if the id was never issued, was dropped, or its thing is gone.
/datum/ai_api_handle_table/proc/resolve(id)
	if(!istext(id))
		return null
	var/datum/weakref/target = targets[id]
	return target?.resolve()

/// Removes a handle from the table.
/datum/ai_api_handle_table/proc/forget(id)
	targets -= id
	ids_by_key -= keys_by_id[id]
	keys_by_id -= id

/// Returns TRUE if the text has the shape of a handle: the prefix and digits only.
/proc/ai_api_looks_like_handle(text)
	var/static/regex/handle_regex = regex(@"^#\d{1,6}$")
	return istext(text) && length(text) <= AI_API_HANDLE_MAX_LENGTH && handle_regex.Find(text)

/// Returns the handle text of the thing as "[#12]" for results, or an empty text if there is no table.
/proc/ai_api_handle_tag(datum/ai_api_handle_table/table, atom/thing)
	var/id = table?.issue(thing)
	return id ? "\[[id]]" : ""

/// Returns the handle table of the brain that plays the mob, or null.
/proc/ai_api_handle_table_of(mob/viewer)
	return viewer?.get_ai_api_brain()?.get_handles()

/datum/ai_api_brain
	/// The handles of the things this brain's tools showed it. Created on first use.
	var/datum/ai_api_handle_table/handle_table

/// Returns this brain's handle table, creating it on first use.
/datum/ai_api_brain/proc/get_handles()
	if(!handle_table)
		handle_table = new
	return handle_table
