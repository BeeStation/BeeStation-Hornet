/**
 * Hands a long list and a short goal to a cheap model and gets back only the relevant lines.
 *
 * The model sees the goal and the numbered lines and nothing else. Its reply is read as whole numbers only, and the lines
 * returned are the original ones: nothing the model wrote reaches the bot, so a player-written name cannot talk its way
 * through. Any failure returns the whole list with a note saying why.
 *
 * pick_lines() waits for the reply, so it may only be called from a tool, which already runs outside the subsystem's tick
 * (see on_turn_response). The wait is a sleep loop that yields the tick.
 */
/datum/ai_api_list_filter
	/// Name shown in the usage line, such as "Claude filter".
	var/source_name = "filter"
	/// Why the filter could not be used, or null.
	var/failure_reason
	/// A sentence for the bot saying what was done to the list, or null if nothing was said.
	var/note
	/// TRUE once the request has finished.
	var/finished = FALSE
	/// The model's reply text, or null.
	var/reply_text
	/// Set when the tool stopped waiting, so a late reply is dropped.
	var/abandoned = FALSE

/datum/ai_api_list_filter/New(source_name)
	. = ..()
	if(source_name)
		src.source_name = "[source_name] filter"

/**
 * Returns the lines relevant to the goal, most relevant first, or all of lines if the filter could not be used.
 * Sets note, and failure_reason if the filter could not be used. Lists of AI_API_FILTER_MIN_ENTRIES or fewer are returned whole.
 */
/datum/ai_api_list_filter/proc/pick_lines(goal, list/lines)
	note = null
	failure_reason = null
	if(length(lines) <= AI_API_FILTER_MIN_ENTRIES)
		return lines
	goal = clean_goal(goal)
	if(!length(goal))
		return lines
	var/list/candidates = lines.Copy(1, min(length(lines), AI_API_FILTER_MAX_CANDIDATES) + 1)
	var/reply = fetch_reply(goal, candidates)
	var/list/picks = isnull(reply) ? null : parse_reply(reply, length(candidates))
	if(!length(picks))
		failure_reason ||= "the filter gave no usable answer"
		note = "(filter unavailable: [failure_reason]; the usual list follows)"
		return lines
	var/list/chosen = list()
	for(var/number in picks)
		chosen += candidates[number]
	note = "([length(chosen)] best of [length(lines)] candidates searched, most relevant first.)"
	return chosen

/// Returns the goal as one line of plain text, cut to the limit.
/datum/ai_api_list_filter/proc/clean_goal(goal)
	if(!istext(goal))
		return ""
	return trim(copytext(replacetext(ai_api_strip_control_chars(goal), "\n", " "), 1, AI_API_FILTER_GOAL_MAX_LENGTH + 1))

/**
 * Returns the entry numbers in a reply, in order, without repeats and without any number outside 1 to count.
 * Anything that is not a plain whole number is ignored, so the reply cannot carry text anywhere.
 */
/datum/ai_api_list_filter/proc/parse_reply(reply, count)
	var/list/picks = list()
	if(!istext(reply))
		return picks
	var/cleaned = replacetext(replacetext(replacetext(reply, "\n", ","), " ", ","), "\t", ",")
	for(var/token in splittext(cleaned, ","))
		if(!length(token) || length(token) > AI_API_FILTER_MAX_NUMBER_DIGITS || !is_digits_only(token))
			continue
		var/number = text2num(token)
		if(number < 1 || number > count || (number in picks))
			continue
		picks += number
		if(length(picks) >= AI_API_FILTER_KEEP)
			break
	return picks

/// Returns the request body: the fixed instruction and the numbered entries.
/datum/ai_api_list_filter/proc/build_body(goal, list/candidates)
	var/list/numbered = list("Goal: [goal]", "Entries:")
	for(var/i in 1 to length(candidates))
		var/entry = copytext(replacetext(ai_api_strip_control_chars("[candidates[i]]"), "\n", " "), 1, AI_API_FILTER_LINE_MAX_LENGTH + 1)
		numbered += "[i]. [entry]"
	return list(
		"model" = SSai_api.cyborg_model,
		"max_tokens" = AI_API_FILTER_MAX_TOKENS,
		"system" = replacetext(AI_API_FILTER_SYSTEM_PROMPT, "%KEEP%", "[AI_API_FILTER_KEEP]"),
		"messages" = list(list("role" = "user", "content" = numbered.Join("\n"))),
	)

/**
 * Sends the request and waits for the reply text. Returns null and sets failure_reason on any failure, including the
 * AI API being switched off or killed, which is also how a reached cost limit shows up.
 * Tests override this to supply a reply without sending anything.
 */
/datum/ai_api_list_filter/proc/fetch_reply(goal, list/candidates)
	var/datum/ai_api_request/request = SSai_api.send_request(build_body(goal, candidates), CALLBACK(src, PROC_REF(on_request_done)), source_name, FALSE)
	if(!request)
		failure_reason = "the AI API is switched off"
		return null
	var/deadline = REALTIMEOFDAY + (SSai_api.request_timeout + AI_API_TIMEOUT_GRACE_SECONDS + AI_API_FILTER_WAIT_MARGIN_SECONDS) SECONDS
	while(!finished && REALTIMEOFDAY < deadline)
		sleep(AI_API_FILTER_POLL_INTERVAL)
	if(!finished)
		abandoned = TRUE
		failure_reason = "the request took too long"
		return null
	return reply_text

/// Reads the finished request. Called by the subsystem, once.
/datum/ai_api_list_filter/proc/on_request_done(datum/ai_api_request/request)
	if(abandoned)
		return
	finished = TRUE
	if(request.error)
		failure_reason = request.error
		return
	var/list/content = request.response?["content"]
	if(!islist(content))
		return
	for(var/list/block in content)
		if(block["type"] == "text" && istext(block["text"]))
			reply_text = block["text"]
			return

/// Returns TRUE if the text is made of the digits 0 to 9 and nothing else.
/datum/ai_api_list_filter/proc/is_digits_only(text)
	for(var/i in 1 to length(text))
		var/code = text2ascii(text, i)
		if(code < AI_API_FILTER_ASCII_ZERO || code > AI_API_FILTER_ASCII_NINE)
			return FALSE
	return TRUE
