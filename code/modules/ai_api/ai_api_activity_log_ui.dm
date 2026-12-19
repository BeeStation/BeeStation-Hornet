/**
 * The live activity log interface. One datum per open window.
 *
 * Every entry gets an id that only grows, so the window can merge what it receives and ignore repeats.
 * The datum remembers the newest id it sent and only sends entries after it. Entry text is untrusted
 * (radio and chat from players): it is sent as plain strings and the interface renders it as text.
 */
/datum/ai_api_activity_log_ui
	/// The log shown. Defaults to the subsystem's log.
	var/datum/ai_api_activity_log/log
	/// Entry to id. Ids grow with the order entries were added.
	var/list/ids = list()
	/// Id given to the newest entry.
	var/last_id = 0
	/// Newest id already sent to the window.
	var/sent_up_to = 0
	/// Lowest id already sent to the window, or 0 when nothing was sent yet.
	var/oldest_sent_id = 0
	/// Entries a "load older" action prepared for the next update, oldest first.
	var/list/pending_older = list()
	/// Source names in the order they were first sent. The window colours them by position.
	var/list/sources = list()

/datum/ai_api_activity_log_ui/New(datum/ai_api_activity_log/log)
	. = ..()
	src.log = log || SSai_api?.activity_log

/datum/ai_api_activity_log_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, AI_API_LOG_UI_INTERFACE, AI_API_LOG_UI_TITLE)
		ui.set_autoupdate(TRUE)
		ui.open()

/datum/ai_api_activity_log_ui/ui_state(mob/user)
	return GLOB.ai_api_activity_log_state

/datum/ai_api_activity_log_ui/ui_static_data(mob/user)
	return list("kinds" = GLOB.ai_api_activity_kinds)

/datum/ai_api_activity_log_ui/ui_data(mob/user)
	var/list/data = list()
	if(!SSai_api?.can_control(user?.client))
		return data
	sync_ids()
	data["entries"] = take_new_entries()
	data["older"] = pending_older
	pending_older = list()
	data["has_older"] = has_older_entries()
	data["sources"] = sources
	data["agent_costs"] = SSai_api.cost_ledger.get_data()
	data["total_cost"] = SSai_api.total_cost
	data["activity"] = get_activity()
	return data

/datum/ai_api_activity_log_ui/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(!SSai_api?.can_control(usr?.client))
		return
	switch(action)
		if(AI_API_LOG_UI_ACTION_OLDER)
			prepare_older_page()
			return TRUE

/// Returns what each agent has going on, as list("agent", "items") per agent that has something, at most AI_API_ACTIVE_ITEMS_MAX items in all.
/datum/ai_api_activity_log_ui/proc/get_activity()
	var/list/result = list()
	var/budget = AI_API_ACTIVE_ITEMS_MAX
	for(var/datum/ai_api_brain/brain as anything in SSai_api.brains)
		if(budget <= 0)
			break
		var/list/items = brain.get_active_items()
		if(!length(items))
			continue
		if(length(items) > budget)
			items.len = budget
		budget -= length(items)
		result += list(list("agent" = brain.source_name, "items" = items))
	return result

/// Gives an id to every entry that has none. Walks back from the newest entry and stops at the first known one.
/datum/ai_api_activity_log_ui/proc/sync_ids()
	if(!log)
		return
	var/list/entries = log.entries
	var/first_unknown = length(entries) + 1
	while(first_unknown > 1 && !ids[entries[first_unknown - 1]])
		first_unknown--
	for(var/i in first_unknown to length(entries))
		var/datum/ai_api_activity_entry/entry = entries[i]
		ids[entry] = ++last_id
		if(!(entry.source in sources)) // Oldest first here, so sources keep the order first seen.
			sources += entry.source
	if(length(ids) > AI_API_LOG_UI_MAX_TRACKED)
		forget_dropped_entries()

/// Forgets the ids of entries that already left the log.
/datum/ai_api_activity_log_ui/proc/forget_dropped_entries()
	var/list/kept = list()
	for(var/entry in log.entries)
		kept[entry] = ids[entry]
	ids = kept

/// Returns the formatted entries not sent yet, oldest first, at most one page. The first call sends the newest page.
/datum/ai_api_activity_log_ui/proc/take_new_entries()
	var/list/result = list()
	if(!log)
		return result
	var/list/entries = log.entries
	for(var/i in length(entries) to 1 step -1)
		var/datum/ai_api_activity_entry/entry = entries[i]
		if(ids[entry] <= sent_up_to || length(result) >= AI_API_LOG_UI_PAGE_SIZE)
			break
		result.Insert(1, list(format_entry(entry)))
	if(!length(result))
		return result
	sent_up_to = last_id
	if(!oldest_sent_id)
		var/list/first = result[1]
		oldest_sent_id = first["id"]
	return result

/// Prepares the page of entries just older than the oldest one sent, for the next update.
/datum/ai_api_activity_log_ui/proc/prepare_older_page()
	if(!log)
		return
	sync_ids()
	var/list/page = list()
	var/list/entries = log.entries
	for(var/i in length(entries) to 1 step -1)
		var/datum/ai_api_activity_entry/entry = entries[i]
		if(ids[entry] >= oldest_sent_id)
			continue
		if(length(page) >= AI_API_LOG_UI_PAGE_SIZE)
			break
		page.Insert(1, list(format_entry(entry)))
	if(!length(page))
		return
	var/list/first = page[1]
	oldest_sent_id = first["id"]
	pending_older += page

/// Returns TRUE if the log still holds entries older than the oldest one sent.
/datum/ai_api_activity_log_ui/proc/has_older_entries()
	if(!log || !length(log.entries) || !oldest_sent_id)
		return FALSE
	var/datum/ai_api_activity_entry/oldest = log.entries[1]
	return ids[oldest] < oldest_sent_id

/// Turns an entry into plain data for the window.
/datum/ai_api_activity_log_ui/proc/format_entry(datum/ai_api_activity_entry/entry)
	return list(
		"id" = ids[entry],
		"time" = entry.station_time,
		"source" = entry.source,
		"kind" = entry.kind,
		"text" = entry.text,
	)
