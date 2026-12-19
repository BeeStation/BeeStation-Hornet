// The report_issue tool: out-of-character feedback from the AI and cyborgs to the developers.

/// Lets any brain note a bug, a tool that misbehaves or a task it cannot do. Players never see it.
/datum/ai_api_tool/report_issue
	name = "report_issue"
	description = "OUT OF CHARACTER note to developers about a bug, misbehaving tool or task you can't do. Never shown to players; not for talking to the crew."

/datum/ai_api_tool/report_issue/build_input_schema()
	return make_schema(list(
		"kind" = choice_property("What it is about.", AI_API_ISSUE_KINDS),
		"tool" = text_property("Tool involved, if any.", AI_API_ISSUE_MAX_NAME),
		"summary" = text_property("One line.", AI_API_ISSUE_MAX_SUMMARY),
		"details" = text_property("Tried, happened, expected. Quote the exact error.", AI_API_ISSUE_MAX_DETAILS),
	), list("kind", "summary"))

/datum/ai_api_tool/report_issue/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/kind = get_choice_arg(input, "kind", AI_API_ISSUE_KINDS)
	if(!kind)
		return error("kind must be one of: [jointext(AI_API_ISSUE_KINDS, ", ")], not [echo_text(input?["kind"])]. summary is required (up to [AI_API_ISSUE_MAX_SUMMARY] characters); tool and details are optional.")
	var/summary = ai_api_issue_clean_text(input["summary"], AI_API_ISSUE_MAX_SUMMARY)
	if(!length(summary))
		return error("summary is required: one line of up to [AI_API_ISSUE_MAX_SUMMARY] characters saying what went wrong. Put the exact error in details.")
	var/datum/ai_api_issue_log/issue_log = ai_api_get_issue_log()
	var/brain_name = ai_api_issue_clean_text(brain.source_name, AI_API_ISSUE_MAX_NAME)
	if(issue_log.is_capped(brain_name))
		return error("You have already sent [AI_API_ISSUES_MAX_PER_BRAIN] reports this round, the most allowed. Keep playing; do not report more.")
	var/tool_name = ai_api_issue_clean_text(input["tool"], AI_API_ISSUE_MAX_NAME)
	var/details = ai_api_issue_clean_text(input["details"], AI_API_ISSUE_MAX_DETAILS, TRUE)
	if(!issue_log.record(brain_name, kind, tool_name, summary, details))
		return error("The report could not be saved. Keep playing.")
	return success("Report sent to the developers (out of character; no player saw it). Keep playing your role.")
