// Chat the game sends to a mob the brain plays ("The airlock is bolted.", a scanner report). A clientless mob drops
// it, so to_chat hands it to note_feedback() and the model reads it with the tool result it belongs to, or with the
// next request.

/// A capped list of plain-text chat lines. Drops the oldest lines when full.
/datum/ai_api_feedback_buffer
	/// The lines, oldest first.
	var/list/lines = list()
	/// Total characters of all lines.
	var/chars = 0
	/// The line added last, for dropping repeats.
	var/last_line

/// Adds a line unless it repeats the previous one. Drops the oldest lines to stay within the caps.
/datum/ai_api_feedback_buffer/proc/add(line)
	if(line == last_line)
		return
	last_line = line
	lines += line
	chars += length(line)
	while(length(lines) > AI_API_FEEDBACK_MAX_LINES || (chars > AI_API_FEEDBACK_MAX_CHARS && length(lines) > 1))
		chars -= length(lines[1])
		lines.Cut(1, 2)

/// Returns all lines as one text and empties the buffer. Returns null if it was empty.
/datum/ai_api_feedback_buffer/proc/take_text()
	if(!length(lines))
		return null
	. = lines.Join("\n")
	lines = list()
	chars = 0
	last_line = null

/// Returns the plain text of a chat message: tags removed, entities decoded, whitespace collapsed, control characters stripped, length capped.
/proc/ai_api_chat_to_plain_text(html)
	var/static/regex/line_breaks = regex(@"<(br|/p|/div)[^>]*>", "gi")
	var/static/regex/tags = regex(@"<[^>]*>", "g")
	var/static/regex/whitespace = regex(@"\s+", "g")
	var/text = tags.Replace(line_breaks.Replace("[html]", " "), "") // Inline tags such as <b> sit inside words and sentences.
	text = whitespace.Replace(html_decode(ai_api_strip_control_chars(text)), " ")
	return copytext(trim(text), 1, AI_API_FEEDBACK_MAX_LINE_LENGTH + 1)

/// Returns TRUE if the chat line is routine spam the model gains nothing from. Matches the start of the line, case-insensitively.
/proc/ai_api_is_noise_feedback(text)
	// Keep this list conservative: a line that could explain a failure must never be here.
	var/static/list/noise_prefixes = list(
		"You hear ", // Ambient sounds.
		"Laws synced with AI",
		"AI signal lost, unable to sync laws",
		"No AI selected to sync laws",
	)
	if(findtext(text, "--- ") == 1 && findtext(text, " alarms cleared. - ")) // The alarm summary of cleared alarms; a new alarm is never dropped.
		return TRUE
	for(var/prefix in noise_prefixes)
		if(findtext(text, prefix) == 1)
			return TRUE
	return FALSE

/// Returns TRUE if the chat line is part of a law change notice or law dump that an event already reports. Chat during a tool is kept: the tool asked for it.
/datum/ai_api_brain/proc/is_repeated_law_feedback(text)
	if(capturing_tool_feedback)
		return FALSE
	if(world.time == law_dump_time) // The law lines and the master line follow the header in the same tick.
		return TRUE
	for(var/header in AI_API_FEEDBACK_LAW_HEADERS)
		if(findtext(text, header) == 1)
			law_dump_time = world.time
			return TRUE
	return FALSE

/// Takes a chat message sent to the mob this brain plays. Called from to_chat, so it must stay cheap.
/datum/ai_api_brain/proc/note_feedback(html)
	var/text = ai_api_chat_to_plain_text(html)
	if(!length(text) || ai_api_is_noise_feedback(text) || is_repeated_law_feedback(text))
		return
	var/datum/ai_api_feedback_buffer/buffer = capturing_tool_feedback ? tool_feedback : idle_feedback
	buffer.add(text)

/// Starts collecting chat for the tool that is about to run.
/datum/ai_api_brain/proc/begin_tool_feedback()
	capturing_tool_feedback = TRUE
	tool_feedback.take_text()

/// Stops collecting and appends what the tool caused to its result.
/datum/ai_api_brain/proc/end_tool_feedback(datum/ai_api_tool_result/result)
	capturing_tool_feedback = FALSE
	var/text = tool_feedback.take_text()
	if(text)
		result.text = "[result.text]\nGame messages:\n[text]"

/// Queues the chat that arrived outside a tool call as one event. Called when a turn is built, so it rides with the next request.
/datum/ai_api_brain/proc/queue_feedback_event()
	var/text = idle_feedback.take_text()
	if(text)
		queue_event(AI_API_EVENT_FEEDBACK, text)

/// Returns the brain that plays this mob, or null. Overridden by mobs a brain can play.
/mob/proc/get_ai_api_brain()
	RETURN_TYPE(/datum/ai_api_brain)
	return null

/mob/living/silicon/ai/get_ai_api_brain()
	RETURN_TYPE(/datum/ai_api_brain/ai)
	return ai_api_brain

/mob/living/silicon/robot/get_ai_api_brain()
	RETURN_TYPE(/datum/ai_api_brain/cyborg)
	return ai_api_brain

/// Hands a chat message to the brain of every clientless mob in a list of to_chat targets.
/proc/ai_api_note_chat_targets(list/targets, html)
	for(var/target in targets)
		if(!ismob(target))
			continue
		var/mob/target_mob = target
		if(!target_mob.client)
			target_mob.get_ai_api_brain()?.note_feedback(html)

/datum/ai_api_brain
	/// Chat that arrived while no tool was running. Becomes a feedback event with the next request.
	var/datum/ai_api_feedback_buffer/idle_feedback = new
	/// Chat that arrives while a tool runs. Appended to that tool's result.
	var/datum/ai_api_feedback_buffer/tool_feedback = new
	/// TRUE while a tool executes.
	var/capturing_tool_feedback = FALSE
	/// world.time of the last law header chat line, so the law lines that follow it in the same tick are dropped too.
	var/law_dump_time = -1
