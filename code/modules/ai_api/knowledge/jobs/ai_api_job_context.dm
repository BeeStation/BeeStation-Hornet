// How jobs show in the context block of the prompt: one line per open job.

/// Returns one line per open job, or "" with none. Add it to get_context_sections().
/datum/ai_api_brain/silicon/proc/get_jobs_section()
	var/datum/ai_api_job_list/job_list = get_jobs()
	if(!length(job_list.jobs) && !length(job_list.delegated))
		return ""
	var/list/lines = list("Open jobs (job tool; close each only after checking it is done):")
	for(var/datum/ai_api_job/job as anything in job_list.jobs)
		lines += job.get_context_line(src)
	for(var/datum/ai_api_job/job as anything in job_list.delegated)
		lines += job.get_context_line(src)
	return lines.Join("\n")

/// Returns the job as one line for the viewer: id, goal, done when, step, last progress, and whether it is snoozed or handed out.
/datum/ai_api_job/proc/get_context_line(datum/ai_api_brain/viewer)
	var/list/parts = list("[get_tag()] \"[goal]\"", "done when: [done_when]")
	if(current_step)
		parts += get_step_text()
	if(length(notes))
		parts += "last: [get_last_note()]"
	if(is_delegated())
		parts += get_assignee() == viewer ? "given by [get_owner()?.source_name || "your AI"]" : "assigned to [get_assignee_name()]"
	if(is_snoozed())
		parts += "snoozed until [ai_api_format_round_time(snoozed_until - SSticker.round_start_time)]"
	return "- [parts.Join("; ")]"
