// The working checklist of a brain. It lives outside the history, so it survives compaction.

/// A short checklist the model keeps for long jobs. Plain parallel lists: items are text plus a status.
/datum/ai_api_task_list
	/// Text of each item, in order.
	var/list/texts = list()
	/// Status of each item, in the same order as texts.
	var/list/statuses = list()

/// Returns the statuses an item can have.
/proc/ai_api_task_statuses()
	return list(AI_API_TASK_PENDING, AI_API_TASK_IN_PROGRESS, AI_API_TASK_DONE)

/// Returns the number of items.
/datum/ai_api_task_list/proc/count()
	return length(texts)

/// Returns text cleaned for the list: one line, no angle brackets, trimmed. Returns null if it is empty or too long.
/datum/ai_api_task_list/proc/clean_text(value)
	if(!istext(value))
		return null
	var/cleaned = trim(replacetext(replacetext(replacetext(replacetext(value, "\n", " "), "\t", " "), "<", ""), ">", ""))
	if(!length(cleaned) || length(cleaned) > AI_API_TASK_LIST_MAX_TEXT)
		return null
	return cleaned

/// Replaces the whole list with raw_items (a list of text or of assoc lists with text and status).
/// Returns null on success, or an error sentence. The list is left unchanged on error.
/datum/ai_api_task_list/proc/set_items(list/raw_items)
	if(!islist(raw_items) || !length(raw_items))
		return "items must be a non-empty list of objects like {\"text\": \"Check pump\", \"status\": \"pending\"}. Use command clear to empty the list."
	if(length(raw_items) > AI_API_TASK_LIST_MAX_ITEMS)
		return "items has [length(raw_items)] entries, over the limit of [AI_API_TASK_LIST_MAX_ITEMS]. Merge small steps."
	var/list/new_texts = list()
	var/list/new_statuses = list()
	for(var/i in 1 to length(raw_items))
		var/entry = raw_items[i]
		var/raw_text = entry
		var/raw_status = AI_API_TASK_PENDING
		if(islist(entry))
			var/list/entry_list = entry
			raw_text = entry_list["text"]
			raw_status = entry_list["status"] || AI_API_TASK_PENDING
		var/item_text = clean_text(raw_text)
		if(!item_text)
			return "Item [i] has no usable text. Each item needs text of 1 to [AI_API_TASK_LIST_MAX_TEXT] characters."
		if(!istext(raw_status) || !(raw_status in ai_api_task_statuses()))
			return "Item [i] has an invalid status. Use one of: [jointext(ai_api_task_statuses(), ", ")]."
		new_texts += item_text
		new_statuses += raw_status
	texts = new_texts
	statuses = new_statuses
	return null

/// Changes the status of item index. Returns null on success, or an error sentence.
/datum/ai_api_task_list/proc/update_status(index, status)
	if(!isnum(index) || index != round(index) || index < 1 || index > length(texts))
		return length(texts) ? "index must be a whole number from 1 to [length(texts)]." : "The list is empty. Use command set or add first."
	if(!istext(status) || !(status in ai_api_task_statuses()))
		return "status must be one of: [jointext(ai_api_task_statuses(), ", ")]."
	statuses[index] = status
	return null

/// Appends one item. Returns null on success, or an error sentence.
/datum/ai_api_task_list/proc/add_item(raw_text, status = AI_API_TASK_PENDING)
	if(length(texts) >= AI_API_TASK_LIST_MAX_ITEMS)
		return "The list already has [AI_API_TASK_LIST_MAX_ITEMS] items. Finish some and use command set to replace the list."
	var/item_text = clean_text(raw_text)
	if(!item_text)
		return "text must be 1 to [AI_API_TASK_LIST_MAX_TEXT] characters."
	if(!istext(status) || !(status in ai_api_task_statuses()))
		return "status must be one of: [jointext(ai_api_task_statuses(), ", ")]."
	texts += item_text
	statuses += status
	return null

/// Empties the list.
/datum/ai_api_task_list/proc/clear()
	texts = list()
	statuses = list()

/// Returns the items as numbered lines, or a note that the list is empty.
/datum/ai_api_task_list/proc/get_view_text()
	if(!length(texts))
		return "The task list is empty."
	return get_lines_text()

/// Returns "1. [done] text" lines joined by newlines.
/datum/ai_api_task_list/proc/get_lines_text()
	var/list/lines = list()
	for(var/i in 1 to length(texts))
		lines += "[i]. \[[statuses[i]]\] [texts[i]]"
	return jointext(lines, "\n")

/// Returns the block for the trailing context, or "" when the list is empty. The text only changes when the list does.
/datum/ai_api_task_list/proc/get_context_text()
	if(!length(texts))
		return ""
	return "<[AI_API_TASK_CONTEXT_TAG]>\n[get_lines_text()]\n</[AI_API_TASK_CONTEXT_TAG]>"

/// The brain's task list, made on first use. Kept outside the history so compaction does not lose it.
/datum/ai_api_brain
	var/datum/ai_api_task_list/task_list

/// Returns the task list of this brain, creating it if needed.
/datum/ai_api_brain/proc/get_task_list()
	if(!task_list)
		task_list = new
	return task_list
