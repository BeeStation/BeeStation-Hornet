/// Lets the owner or an admin read the AI's memories and wipe them.

/// Lists the memories, then shows the one picked. Memory text is model-written, so it is escaped before display.
/datum/ai_api_control_menu/proc/view_memories(client/user)
	to_chat(user, span_notice("[html_encode(ai_api_memory_listing())]"), confidential = TRUE)
	var/path = tgui_input_text(user, "Path of a memory to read, such as /memories/notes.md. Leave empty to stop.", AI_API_CONTROL_TITLE, max_length = AI_API_CONTROL_MAX_TEXT_LENGTH, encode = FALSE)
	user = get_controller()
	if(!user || !path)
		return
	to_chat(user, span_notice("<pre>[html_encode(ai_api_memory_read(path))]</pre>"), confidential = TRUE)

/// Wipes the round scratch memories. The owner may also wipe the memories kept between rounds.
/datum/ai_api_control_menu/proc/wipe_memories(client/user)
	var/list/options = list(AI_API_MEMORY_WIPE_ROUND)
	if(SSai_api.is_owner(user))
		options += AI_API_MEMORY_WIPE_ALL
	options += AI_API_MEMORY_WIPE_CANCEL
	var/choice = tgui_alert(user, "Wipe the AI's memories? This cannot be undone.", AI_API_CONTROL_TITLE, options)
	user = get_controller()
	if(!user || !(choice in options) || choice == AI_API_MEMORY_WIPE_CANCEL)
		return
	var/include_persistent = (choice == AI_API_MEMORY_WIPE_ALL)
	if(include_persistent && !SSai_api.is_owner(user))
		return
	var/deleted = ai_api_memory_wipe(include_persistent)
	SSai_api.log_activity(AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_CONTROL, "[user.ckey] wiped [deleted] AI memory file(s) ([choice]).")
	to_chat(user, span_notice("Deleted [deleted] memory file(s)."), confidential = TRUE)
