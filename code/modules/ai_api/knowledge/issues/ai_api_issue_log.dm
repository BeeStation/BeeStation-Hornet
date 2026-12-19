/**
 * Collects the AI's and cyborgs' out-of-character reports about bugs and trouble with tasks, for the developers.
 *
 * Every report is one markdown block appended to a file under data/. When the file is too big it is moved to the
 * "old" file and a new one starts. The tool is in ai_api_issue_tool.dm.
 */
GLOBAL_DATUM(ai_api_issue_log, /datum/ai_api_issue_log)
GLOBAL_PROTECT(ai_api_issue_log)

/// The one log that uses the real files. Created on first use.
/proc/ai_api_get_issue_log()
	if(!GLOB.ai_api_issue_log)
		GLOB.ai_api_issue_log = new /datum/ai_api_issue_log(AI_API_ISSUES_FILE, AI_API_ISSUES_OLD_FILE)
	return GLOB.ai_api_issue_log

/// Returns text from outside made safe to store: html removed, one newline style, no control characters, trimmed and cut to max_length. Details keep their line breaks when keep_lines is set.
/proc/ai_api_issue_clean_text(text, max_length, keep_lines = FALSE)
	if(!istext(text))
		return ""
	var/carriage_return = ascii2text(13)
	text = replacetext(replacetext(text, "[carriage_return]\n", "\n"), carriage_return, "\n")
	var/static/regex/html_tag = regex(@"<[^>]*>", "g")
	text = html_tag.Replace(ai_api_strip_control_chars(text), "")
	if(!keep_lines)
		text = replacetext(text, "\n", " ")
	text = replacetext(replacetext(text, "<", ""), ">", "")
	return trim(copytext(trim(text), 1, max_length + 1))

GENERAL_PROTECT_DATUM(/datum/ai_api_issue_log)

/datum/ai_api_issue_log
	/// File reports are appended to. Tests give their own.
	var/save_path
	/// File the full file is moved to.
	var/old_path
	/// Brain name to reports sent this round.
	var/list/counts = list()

/datum/ai_api_issue_log/New(save_path, old_path)
	src.save_path = save_path
	src.old_path = old_path

/// Whether the brain has used up its reports for the round.
/datum/ai_api_issue_log/proc/is_capped(brain_name)
	return counts[brain_name] >= AI_API_ISSUES_MAX_PER_BRAIN

/// Writes one report and logs it to the activity log. Returns FALSE if the brain is capped or the file could not be written. Inputs must already be cleaned.
/datum/ai_api_issue_log/proc/record(brain_name, kind, tool_name, summary, details)
	if(IsAdminAdvancedProcCall() || is_capped(brain_name) || !save_path)
		return FALSE
	rotate_if_full()
	rustg_file_append(build_entry(brain_name, kind, tool_name, summary, details), save_path)
	if(!fexists(save_path))
		return FALSE
	counts[brain_name]++
	SSai_api.log_activity(brain_name, AI_API_ACTIVITY_ISSUE, "[kind][length(tool_name) ? " ([tool_name])" : ""]: [summary]")
	return TRUE

/// Moves the file to the old file when it is over the size limit.
/datum/ai_api_issue_log/proc/rotate_if_full()
	if(!old_path || !fexists(save_path) || length(file(save_path)) < AI_API_ISSUES_MAX_FILE_BYTES)
		return
	fdel(old_path)
	fcopy(save_path, old_path)
	fdel(save_path)

/// Returns the markdown block of one report.
/datum/ai_api_issue_log/proc/build_entry(brain_name, kind, tool_name, summary, details)
	var/list/lines = list(
		"## [kind]: [summary]",
		"- round: [GLOB.round_id || "unknown"], station time [station_time_timestamp()], map [SSmapping?.current_map?.map_name || "unknown"]",
		"- brain: [brain_name]",
		"- tool: [length(tool_name) ? tool_name : "(none)"]",
	)
	if(length(details))
		lines += "- details: [replacetext(details, "\n", "\n  ")]"
	lines += "- last tool calls:"
	var/list/calls = get_recent_calls(brain_name)
	if(!length(calls))
		lines += "  - (none)"
	for(var/call_text in calls)
		lines += "  - [call_text]"
	return "[lines.Join("\n")]\n\n"

/// Returns text lines of the brain's latest tool calls, newest first, each with its capped result. The call that is running now is skipped.
/datum/ai_api_issue_log/proc/get_recent_calls(brain_name)
	var/list/calls = list()
	var/result_text
	var/skipped_current = FALSE
	var/list/entries = SSai_api?.activity_log?.entries
	var/searched = 0
	for(var/i in length(entries) to 1 step -1)
		if(length(calls) >= AI_API_ISSUE_RECENT_CALLS || searched++ >= AI_API_ISSUE_SEARCH_ENTRIES)
			break
		var/datum/ai_api_activity_entry/entry = entries[i]
		if(entry.source != brain_name)
			continue
		if(entry.kind == AI_API_ACTIVITY_TOOL_RESULT)
			result_text = entry.text
		else if(entry.kind == AI_API_ACTIVITY_TOOL_CALL)
			if(!skipped_current)
				skipped_current = TRUE
				result_text = null
				continue
			calls += "[ai_api_issue_clean_text(entry.text, AI_API_MAX_LOGGED_INPUT)] result: [result_text ? ai_api_issue_clean_text(result_text, AI_API_ISSUE_MAX_RESULT) : "(no result)"]"
			result_text = null
	return calls
