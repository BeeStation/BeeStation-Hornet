/**
 * Large tool output the model can search and read in parts instead of receiving whole.
 *
 * A tool that produces more text than fits in a result stores the full text here as numbered lines and returns
 * a short id such as "ref-3". The model then uses search_reference and read_reference on it.
 * References expire after a short time and only a few are kept, so the store stays small.
 */
/datum/ai_api_reference
	/// The id the model uses, such as "ref-3".
	var/id
	/// What the reference holds, such as "interface data".
	var/title
	/// The text, one entry per line.
	var/list/lines
	/// world.time after which the reference is gone.
	var/expires_at

/datum/ai_api_reference/New(id, title, list/lines)
	src.id = id
	src.title = title
	src.lines = lines
	expires_at = world.time + AI_API_REFERENCE_LIFETIME

/// The references of one brain.
/datum/ai_api_reference_store
	/// Assoc list of id to reference, oldest first.
	var/list/references = list()
	/// Number of the next id.
	var/next_number = 1

/// Stores the lines and returns the new reference's id. Drops expired references and the oldest beyond the cap.
/datum/ai_api_reference_store/proc/store(title, list/lines)
	remove_expired()
	while(length(references) >= AI_API_REFERENCE_MAX_STORED)
		references.Cut(1, 2)
	var/id = "ref-[next_number++]"
	references[id] = new /datum/ai_api_reference(id, title, lines)
	return id

/// Returns the live reference with that id, or null.
/datum/ai_api_reference_store/proc/get(id)
	remove_expired()
	return references[id]

/// Drops every reference whose time is up.
/datum/ai_api_reference_store/proc/remove_expired()
	for(var/id in references)
		var/datum/ai_api_reference/reference = references[id]
		if(world.time > reference.expires_at)
			references -= id

/// Returns the ids of the live references, for error messages.
/datum/ai_api_reference_store/proc/get_ids()
	remove_expired()
	return assoc_to_keys(references)

/datum/ai_api_brain
	/// Large tool output saved for search_reference and read_reference. Created on first use.
	var/datum/ai_api_reference_store/reference_store

/// Returns the text as it goes to the model: whole if it fits, else its start and a note that the full text is saved as a reference to search and read.
/datum/ai_api_brain/proc/fit_result_text(text)
	if(length(text) <= AI_API_MAX_TOOL_RESULT_LENGTH)
		return text
	var/reference_id = get_reference_store().store("tool result", splittext(text, "\n"))
	var/note = "\n(Cut: the full result is saved as [reference_id] for [DisplayTimeText(AI_API_REFERENCE_LIFETIME)]. Use search_reference to find lines and read_reference to read them.)"
	return "[copytext(text, 1, AI_API_MAX_TOOL_RESULT_LENGTH - AI_API_RESULT_SPILL_NOTE_ROOM + 1)][note]"

/// Returns this brain's reference store, creating it on first use.
/datum/ai_api_brain/proc/get_reference_store()
	RETURN_TYPE(/datum/ai_api_reference_store)
	if(!reference_store)
		reference_store = new
	return reference_store
