// How the planner checks on its agents (the front desk and its linked Claude cyborgs): the check_agents tool,
// and the check-in note it gets with the rounds digest.

/// The planner's one-call look at what each of its agents is doing, whether it follows the laws, and the jobs and standing notes it holds.
/datum/ai_api_tool/check_agents
	name = "check_agents"
	description = "List each cyborg and the front desk: task, jobs, duties, law guide state, standing notes. Fix with planner_to_cyborgs, tell_front_desk, assign_job."

/datum/ai_api_tool/check_agents/build_input_schema()
	return make_schema(list(
		"name" = text_property("One agent's name, or front desk. Omit for all.", AI_API_SILICON_MAX_NAME_LENGTH),
	), list())

/datum/ai_api_tool/check_agents/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/ai/planner/planner = brain
	if(!istype(planner) || !planner.front_desk || !isAI(planner.pawn))
		return error("Only the planner of an AI can check its agents. Call check_agents with no arguments, or name one agent.")
	var/wanted = input?["name"]
	if(!isnull(wanted) && !get_text_arg(input, "name", AI_API_SILICON_MAX_NAME_LENGTH))
		return error("Not checked: [describe_text_arg_problem(input, "name", AI_API_SILICON_MAX_NAME_LENGTH)] Give one agent's name or \"front desk\", or no name for all.")
	var/list/lines = describe_agents(planner, wanted ? LOWER_TEXT(trim(wanted)) : null)
	if(!length(lines))
		return error("No agent is called [echo_text(wanted)]. Agents: front desk, [english_list(get_cyborg_names(planner))].")
	var/text = lines.Join("\n")
	if(length(text) > AI_API_TIERS_CHECK_MAX_LENGTH)
		text = "[copytext(text, 1, AI_API_TIERS_CHECK_MAX_LENGTH)]... (cut: name one agent to see more)"
	return success(text)

/// Returns the names of the Claude cyborgs the planner may name.
/datum/ai_api_tool/check_agents/proc/get_cyborg_names(datum/ai_api_brain/ai/planner/planner)
	var/list/names = list()
	for(var/mob/living/silicon/robot/cyborg as anything in planner.get_nameable_cyborgs())
		if(cyborg.ai_api_brain)
			names += planner.escape_untrusted_text(cyborg.real_name, AI_API_SILICON_MAX_NAME_LENGTH)
	return names

/// Returns one line per agent that the filter (lowercase name part, or null for everyone) matches.
/datum/ai_api_tool/check_agents/proc/describe_agents(datum/ai_api_brain/ai/planner/planner, filter)
	var/list/lines = list()
	if(!filter || findtext(AI_API_TIERS_FRONT_DESK_NAME, filter))
		lines += describe_front_desk(planner)
	for(var/mob/living/silicon/robot/cyborg as anything in planner.get_nameable_cyborgs())
		if(!cyborg.ai_api_brain || (filter && !findtext(LOWER_TEXT(cyborg.real_name), filter)))
			continue
		lines += describe_cyborg(planner, cyborg)
	return lines

/// Returns the text cut to the length of one piece of an agent's line and escaped.
/datum/ai_api_tool/check_agents/proc/short(datum/ai_api_brain/ai/planner/planner, text)
	return planner.escape_untrusted_text(text, AI_API_TIERS_CHECK_PART_LENGTH)

/// Returns the open jobs of the brain as "#J1 goal (progress)", at most AI_API_TIERS_CHECK_MAX_JOBS, or "none".
/datum/ai_api_tool/check_agents/proc/describe_jobs(datum/ai_api_brain/ai/planner/planner, datum/ai_api_brain/silicon/holder)
	var/list/open_jobs = holder.jobs?.jobs
	if(!length(open_jobs))
		return "none"
	var/list/parts = list()
	for(var/datum/ai_api_job/job as anything in open_jobs)
		if(length(parts) >= AI_API_TIERS_CHECK_MAX_JOBS)
			parts += "+[length(open_jobs) - AI_API_TIERS_CHECK_MAX_JOBS] more"
			break
		parts += "#[job.id] [short(planner, job.goal)]"
	return parts.Join("; ")

/// Returns the front desk's line: its open jobs and its standing notes with their ids.
/datum/ai_api_tool/check_agents/proc/describe_front_desk(datum/ai_api_brain/ai/planner/planner)
	var/datum/ai_api_brain/ai/front_desk = planner.front_desk
	var/list/notes = list()
	for(var/id in front_desk.standing_instructions)
		notes += "[id] [short(planner, front_desk.standing_instructions[id])]"
	return "Front desk: jobs: [describe_jobs(planner, front_desk)]. Standing notes: [length(notes) ? notes.Join("; ") : "none"]."

/// Returns a cyborg's line: model, task, jobs, duties, law guide and whether it follows the AI's laws.
/datum/ai_api_tool/check_agents/proc/describe_cyborg(datum/ai_api_brain/ai/planner/planner, mob/living/silicon/robot/cyborg)
	var/datum/ai_api_brain/cyborg/borg_brain = cyborg.ai_api_brain
	var/sync_problem = ai_api_planner_link_get_sync_problem(planner.pawn, cyborg)
	var/guide_state = "no guide"
	if(borg_brain.get_law_guide_holder().law_guide)
		guide_state = borg_brain.is_law_guide_current() ? "guide current" : "guide STALE"
	var/duties_state = "none"
	if(borg_brain.are_duties_stale())
		duties_state = "STALE"
	else if(length(borg_brain.get_duty_texts()))
		duties_state = short(planner, borg_brain.get_duty_texts().Join("; "))
	return "[planner.escape_untrusted_text(cyborg.real_name, AI_API_SILICON_MAX_NAME_LENGTH)] ([short(planner, cyborg.model?.name || "no model")])[sync_problem ? " [sync_problem]" : ""]: task: [short(planner, borg_brain.get_task_text() || "idle")]. Jobs: [describe_jobs(planner, borg_brain)]. Duties: [duties_state]. [guide_state]."

/// The last time the planner was sent the agent check-in note, or null if never.
/datum/ai_api_brain/ai/var/last_agent_check_time

/// Returns TRUE if there is an agent worth checking: a linked Claude cyborg, or a front desk holding jobs or standing notes.
/datum/ai_api_brain/ai/proc/has_agents_to_check()
	for(var/mob/living/silicon/robot/cyborg as anything in get_nameable_cyborgs())
		if(cyborg.ai_api_brain)
			return TRUE
	var/datum/ai_api_brain/ai/primary = get_primary()
	return length(primary.standing_instructions) || length(primary.jobs?.jobs)

/// Tells the planner, at most once per AI_API_TIERS_AGENT_CHECK_INTERVAL, to check on its agents. Nothing goes to the front desk. Returns TRUE if it queued the note.
/datum/ai_api_brain/ai/proc/queue_agent_check()
	if(!planner?.is_available() || !has_agents_to_check())
		return FALSE
	if(!isnull(last_agent_check_time) && world.time - last_agent_check_time < AI_API_TIERS_AGENT_CHECK_INTERVAL)
		return FALSE
	last_agent_check_time = world.time
	for(var/datum/ai_api_event/old_check as anything in planner.events.Copy())
		if(old_check.kind == AI_API_EVENT_AGENT_CHECK)
			planner.events -= old_check // An unread check-in is stale now.
	planner.queue_event(AI_API_EVENT_AGENT_CHECK, AI_API_TIERS_AGENT_CHECK_TEXT)
	return TRUE

/// Clears the standing notes the planner gave the front desk, and the ones it has not read yet, because they were written for laws that are gone. Returns TRUE if there were any.
/datum/ai_api_brain/ai/proc/clear_standing_for_new_laws()
	var/datum/ai_api_brain/ai/primary = get_primary()
	var/had_notes = length(primary.standing_instructions) > 0
	primary.standing_instructions = list()
	for(var/datum/ai_api_event/note as anything in primary.events.Copy())
		if(note.kind == AI_API_EVENT_INTERNAL && findtext(note.text, " standing=\""))
			primary.events -= note
	return had_notes
