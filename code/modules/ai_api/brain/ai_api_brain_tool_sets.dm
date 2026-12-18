// Which tools a brain offers. Every request carries the brain's whole catalogue in "tools", byte-identical each time,
// so the cache never breaks. Tools that only some roles use (malf, cyborg models) are declared with defer_loading: they
// cost nothing until a system message in the history offers them with a tool_addition block, and a tool_removal block
// withdraws them. The offers sit in the history like any message, so they are cached with it.

/// Group label to the typepaths of the deferred tools of that group. Set by build_tools().
/datum/ai_api_brain/var/list/tool_groups = list()
/// Name of each deferred tool to its group label. Empty when the model cannot defer tools.
/datum/ai_api_brain/var/list/deferred_tool_names = list()
/// Names of the deferred tools the role has now. A call to a deferred tool outside this list is refused.
/datum/ai_api_brain/var/list/active_tool_names = list()
/// Names of the deferred tools the history has offered, as of its last system message.
/datum/ai_api_brain/var/list/offered_tool_names = list()
/// The offered names before the system message at the end of the history, restored if it is dropped.
/datum/ai_api_brain/var/list/offered_tool_names_before = list()
/// Names of tools the brain once offered and withdrew, so a call to one can say why it fails.
/datum/ai_api_brain/var/list/retired_tool_names = list()
/// TRUE if the tools of this brain are deferred, see AI_API_INLINE_TOOL_MODELS.
/datum/ai_api_brain/var/defer_tools = FALSE

/// Returns the group labels to the typepaths of the tools of that group. Only groups listed here are deferred. Subtypes override it.
/datum/ai_api_brain/proc/get_tool_groups()
	return list()

/// Returns the group labels the current role offers. Subtypes override it.
/datum/ai_api_brain/proc/get_active_tool_groups()
	return list()

/// Returns TRUE if the brain's model accepts deferred tools.
/datum/ai_api_brain/proc/model_supports_inline_tools()
	return (get_model() in AI_API_INLINE_TOOL_MODELS)

/// Creates the tool instances and their cached definitions. Tool names must be unique.
/datum/ai_api_brain/proc/build_tools()
	tools_by_name = list()
	tool_definitions = list()
	deferred_tool_names = list()
	tool_groups = get_tool_groups()
	defer_tools = model_supports_inline_tools()
	var/list/group_of_type = list()
	for(var/label in tool_groups)
		for(var/tool_type in tool_groups[label])
			group_of_type[tool_type] = label
	for(var/tool_type in get_tool_types())
		var/datum/ai_api_tool/tool = new tool_type()
		if(tools_by_name[tool.name])
			qdel(tool)
			continue
		tools_by_name[tool.name] = tool
		var/list/definition = tool.get_definition()
		if(defer_tools && group_of_type[tool_type])
			definition = definition.Copy()
			definition["defer_loading"] = TRUE
			deferred_tool_names[tool.name] = group_of_type[tool_type]
		tool_definitions += list(definition)
	offered_tool_names = list()
	offered_tool_names_before = list()
	update_active_tools()

/// Works out which deferred tools the role has. Returns the group labels that were gained and lost, as list(gained, lost).
/datum/ai_api_brain/proc/update_active_tools()
	var/list/groups = get_active_tool_groups()
	var/list/active = list()
	for(var/tool_name in deferred_tool_names)
		if(deferred_tool_names[tool_name] in groups)
			active += tool_name
	var/list/gained_groups = list()
	var/list/lost_groups = list()
	for(var/tool_name in active - active_tool_names)
		gained_groups |= deferred_tool_names[tool_name]
	for(var/tool_name in active_tool_names - active)
		lost_groups |= deferred_tool_names[tool_name]
	active_tool_names = active
	return list(gained_groups, lost_groups)

/// Notices a change of role, and tells the model with an event. The offer itself goes into the next request. Called every process tick.
/datum/ai_api_brain/proc/refresh_tools()
	if(!is_attached() || !defer_tools)
		return
	var/list/changes = update_active_tools()
	var/list/lost_names = offered_tool_names - active_tool_names
	retired_tool_names |= lost_names
	retired_tool_names -= active_tool_names
	if(length(changes[1]) || length(changes[2]))
		queue_event(AI_API_EVENT_SYSTEM, describe_tool_change(changes[1], changes[2]))

/// Returns the sentence that tells the model which groups of tools it gained and lost.
/datum/ai_api_brain/proc/describe_tool_change(list/gained, list/lost)
	var/text = "Your tools changed:"
	if(length(gained))
		text += " [english_list(gained)] tools now available."
	if(length(lost))
		text += " [english_list(lost)] tools no longer available."
	return text

/// Appends the system message that offers or withdraws tools, if the history needs one. Only after a user message, as the API requires.
/datum/ai_api_brain/proc/offer_tools()
	if(!defer_tools || !length(history))
		return
	var/list/added = active_tool_names - offered_tool_names
	var/list/removed = offered_tool_names - active_tool_names
	if(!length(added) && !length(removed))
		return
	var/list/last_message = history[length(history)]
	if(last_message["role"] != "user")
		return
	var/list/blocks = list()
	for(var/tool_name in added)
		blocks += list(list("type" = "tool_addition", "tool" = list("type" = "tool_reference", "name" = tool_name)))
	for(var/tool_name in removed)
		blocks += list(list("type" = "tool_removal", "tool" = list("type" = "tool_reference", "name" = tool_name)))
	var/list/groups = list()
	for(var/tool_name in added)
		groups |= deferred_tool_names[tool_name]
	var/list/dropped_groups = list()
	for(var/tool_name in removed)
		dropped_groups |= deferred_tool_names[tool_name]
	// The text block comes last: it can carry the cache breakpoint of the request.
	blocks += list(make_text_block(describe_tool_change(groups, dropped_groups)))
	history += list(list("role" = "system", "content" = blocks))
	offered_tool_names_before = offered_tool_names
	offered_tool_names = active_tool_names.Copy()

/// Removes a system message that ended the history without an assistant reply (a failed request), so no user message follows it.
/datum/ai_api_brain/proc/drop_dangling_tool_message()
	if(!length(history))
		return
	var/list/last_message = history[length(history)]
	if(last_message["role"] != "system")
		return
	history.len--
	offered_tool_names = offered_tool_names_before

/// Forgets what was offered, so the next request offers every tool of the role again. The compaction replaces the messages that held the offers.
/datum/ai_api_brain/proc/forget_offered_tools()
	offered_tool_names = list()
	offered_tool_names_before = list()

/// Returns TRUE if the model may call the tool now: it is not deferred, or its group is offered, or the model cannot defer.
/datum/ai_api_brain/proc/is_tool_available(tool_name)
	return !deferred_tool_names[tool_name] || (tool_name in active_tool_names)

/// Returns the text of the error for a call to a tool the brain does not offer right now.
/datum/ai_api_brain/proc/describe_missing_tool(tool_name)
	var/shown = istext(tool_name) ? copytext(ai_api_strip_control_chars(tool_name), 1, AI_API_TOOL_NAME_ECHO_LENGTH + 1) : "that"
	if(istext(tool_name) && tools_by_name[tool_name])
		return "[shown] is not offered to you now.[get_offer_hint(tool_name)] Use only tools you were offered."
	if(istext(tool_name) && (tool_name in retired_tool_names))
		return "[shown] is no longer one of your tools: your tools changed. Use only the tools you were offered."
	return "[shown] is not one of your tools. Use only the tools you were offered."

/// Returns the length of the tool definitions as the request carries them, and of the part that is not deferred.
/datum/ai_api_brain/proc/get_tools_payload_length(only_cached = FALSE)
	var/total = 0
	for(var/list/definition as anything in tool_definitions)
		if(only_cached && definition["defer_loading"])
			continue
		total += length(json_encode(definition))
	return total

/// Returns TRUE if the request failed with a 400 that is about deferred tools or tool offers, so plain tools may work.
/datum/ai_api_brain/proc/inline_tools_refused(datum/ai_api_request/request)
	if(!defer_tools || request.status_code != AI_API_HTTP_BAD_REQUEST)
		return FALSE
	var/error_text = lowertext("[request.error]")
	for(var/word in AI_API_INLINE_TOOL_ERROR_WORDS)
		if(findtext(error_text, word))
			return TRUE
	return FALSE

/// Gives up deferred tools for this brain: every tool is declared plain and offered, and the offer messages leave the history.
/datum/ai_api_brain/proc/fall_back_to_plain_tools()
	defer_tools = FALSE
	deferred_tool_names = list()
	tool_definitions = list()
	for(var/tool_name in tools_by_name)
		var/datum/ai_api_tool/tool = tools_by_name[tool_name]
		tool_definitions += list(tool.get_definition())
	for(var/index in length(history) to 1 step -1)
		var/list/message = history[index]
		if(message["role"] == "system")
			history.Cut(index, index + 1)
	// The messages the sizes counted are gone, so the cache entry they pointed at no longer applies.
	last_sent_count = 0
	prior_sent_count = 0
	offered_tool_names = list()
	offered_tool_names_before = list()
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_ERROR, AI_API_INLINE_TOOL_REFUSED_TEXT)
	SSai_api.notify_owner_and_admins(span_danger(AI_API_INLINE_TOOL_REFUSED_TEXT))

/// Returns a sentence that says how to get a tool that exists but is not offered. Subtypes with groups the model can switch on override it.
/datum/ai_api_brain/proc/get_offer_hint(tool_name)
	return ""
