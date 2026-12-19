/**
 * Standing duties: short tasks the planner sets for its front desk and cyborgs to do when they have nothing else to do.
 *
 * The AI's front desk holds them. They show in the context of the front desk and of the cyborgs that follow the AI's laws,
 * until the planner sets new ones. A law change makes them out of date, because they were set for the old laws.
 */

/// One standing duty: what to do and who does it.
/datum/ai_api_duty
	/// What to do, in one short line.
	var/text
	/// One of AI_API_PLANNER_LINK_DUTY_TARGETS: who does it.
	var/target

/datum/ai_api_duty/New(text, target)
	. = ..()
	src.text = text
	src.target = target

/// The standing duties the planner set, in order. Held by the front desk.
/datum/ai_api_brain/ai/var/list/datum/ai_api_duty/duties = list()
/// The fingerprint of the laws the duties were set for.
/datum/ai_api_brain/ai/var/duties_law_hash = ""
/// REALTIMEOFDAY of the last idle event the front desk got for its duties, or 0.
/datum/ai_api_brain/ai/var/last_idle_duty_time = 0

/// Replaces the duties with new ones, set for the laws the AI has now. Call it on the brain that holds them.
/datum/ai_api_brain/ai/proc/store_duties(list/datum/ai_api_duty/new_duties)
	duties = new_duties
	duties_law_hash = ai_api_planner_link_law_hash(pawn)

/// Returns the texts of the duties for the targets, escaped. Held by the front desk, so call it on that brain.
/datum/ai_api_brain/ai/proc/get_duties_for(list/targets)
	var/list/texts = list()
	for(var/datum/ai_api_duty/duty as anything in duties)
		if(duty.target in targets)
			texts += escape_untrusted_text(duty.text, AI_API_PLANNER_LINK_MAX_DUTY_LENGTH)
	return texts

/// Returns the texts of the duties this brain does. Nothing for brains that have none.
/datum/ai_api_brain/silicon/proc/get_duty_texts()
	return list()

/// Returns TRUE if the duties this brain would do were set for laws that are gone.
/datum/ai_api_brain/silicon/proc/are_duties_stale()
	return FALSE

/// Returns the duties for the context block: the duties, a note that they are out of date, or "".
/datum/ai_api_brain/silicon/proc/get_duties_section()
	if(are_duties_stale())
		return AI_API_PLANNER_LINK_DUTIES_STALE_TEXT
	var/list/texts = get_duty_texts()
	if(!length(texts))
		return ""
	return "[AI_API_PLANNER_LINK_DUTY_HEADING]: [texts.Join("; ")]"

/// The planner sets duties and does not do them: only the front desk, which holds them, and a brain that plays alone are given them.
/datum/ai_api_brain/ai/get_duty_texts()
	if(tier_role == AI_API_TIER_PLANNER || are_duties_stale())
		return list()
	return get_primary().get_duties_for(list(AI_API_DUTY_FRONT_DESK, AI_API_DUTY_ALL))

/datum/ai_api_brain/ai/are_duties_stale()
	if(tier_role == AI_API_TIER_PLANNER)
		return FALSE
	var/datum/ai_api_brain/ai/primary = get_primary()
	return length(primary.duties) && primary.duties_law_hash != ai_api_planner_link_law_hash(primary.pawn)

/// Returns the front desk of the AI the cyborg takes duties from: its AI, when the AI's laws are the cyborg's, or null.
/datum/ai_api_brain/cyborg/proc/get_duty_giver()
	var/mob/living/silicon/robot/robot_pawn = pawn
	var/mob/living/silicon/ai/linked_ai = robot_pawn.connected_ai
	if(!linked_ai || ai_loss_reason || ai_api_planner_link_get_sync_problem(linked_ai, robot_pawn))
		return null
	return linked_ai.get_ai_api_brain()?.get_primary()

/datum/ai_api_brain/cyborg/get_duty_texts()
	var/datum/ai_api_brain/ai/giver = get_duty_giver()
	if(!giver || are_duties_stale())
		return list()
	return giver.get_duties_for(list(AI_API_DUTY_CYBORGS, AI_API_DUTY_ALL))

/datum/ai_api_brain/cyborg/are_duties_stale()
	var/datum/ai_api_brain/ai/giver = get_duty_giver()
	return giver && length(giver.duties) && giver.duties_law_hash != ai_api_planner_link_law_hash(giver.pawn)

/// Gives an idle front desk, at most once per AI_API_PLANNER_LINK_IDLE_INTERVAL, a low priority event that lists its duties. Call it each tick.
/datum/ai_api_brain/ai/proc/tick_idle_duties()
	if(tier_role != AI_API_TIER_FRONT_DESK || !is_attached() || !can_act())
		return
	if(in_turn || pending_request || length(events))
		return
	if(REALTIMEOFDAY - max(last_request_time, last_idle_duty_time) < AI_API_PLANNER_LINK_IDLE_INTERVAL)
		return
	var/duties_text = get_duties_section()
	if(!length(get_duty_texts()))
		return
	last_idle_duty_time = REALTIMEOFDAY
	queue_event_with_priority(AI_API_EVENT_IDLE, "Nothing has happened for a while. [duties_text]. Do one if it is still useful, or leave it.", AI_API_PRIORITY_LOW)

/// The planner's way to set what its front desk and cyborgs do when they are idle.
/datum/ai_api_tool/set_duties
	name = "set_duties"
	description = "Set up to 6 standing duties for idle work, each for front_desk, cyborgs or all. Replaces the old ones; an empty list clears; no list shows them."

/datum/ai_api_tool/set_duties/build_input_schema()
	var/list/duty_schema = make_schema(list(
		"text" = text_property("What to do, in one short line.", AI_API_PLANNER_LINK_MAX_DUTY_LENGTH),
		"target" = choice_property("Who does it.", AI_API_PLANNER_LINK_DUTY_TARGETS),
	), list("text", "target"))
	return make_schema(list(
		"duties" = list("type" = "array", "description" = "The standing duties. Replaces the current ones.", "maxItems" = AI_API_PLANNER_LINK_MAX_DUTIES, "items" = duty_schema),
	))

/datum/ai_api_tool/set_duties/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_brain/ai/planner/planner = brain
	if(!istype(planner) || !planner.front_desk || !isAI(planner.pawn))
		return error("Only the planner of an AI sets duties.")
	var/datum/ai_api_brain/ai/front_desk = planner.front_desk
	var/list/given = input?["duties"]
	if(isnull(given))
		return success(describe_duties(front_desk))
	var/list/parsed = parse_duties(given)
	if(istext(parsed))
		return error("Duties not set: [parsed]")
	front_desk.store_duties(parsed)
	return success("[length(parsed) ? "Set." : "Cleared."] [describe_duties(front_desk)]")

/// Returns the duties as a list of /datum/ai_api_duty, or the text of what is wrong with the input.
/datum/ai_api_tool/set_duties/proc/parse_duties(list/given)
	if(!islist(given) || length(given) > AI_API_PLANNER_LINK_MAX_DUTIES)
		return "give a list of at most [AI_API_PLANNER_LINK_MAX_DUTIES] duties, each {text, target}."
	var/list/parsed = list()
	for(var/index in 1 to length(given))
		var/list/entry = given[index]
		if(!islist(entry))
			return "duty [index] must be {text, target}, with target one of [english_list(AI_API_PLANNER_LINK_DUTY_TARGETS)]."
		var/text = get_text_arg(entry, "text", AI_API_PLANNER_LINK_MAX_DUTY_LENGTH)
		if(!text)
			return "duty [index]: [describe_text_arg_problem(entry, "text", AI_API_PLANNER_LINK_MAX_DUTY_LENGTH)]"
		var/target = get_choice_arg(entry, "target", AI_API_PLANNER_LINK_DUTY_TARGETS)
		if(!target)
			return "duty [index]: target must be one of [english_list(AI_API_PLANNER_LINK_DUTY_TARGETS)], not [echo_text(entry["target"])]."
		parsed += new /datum/ai_api_duty(ai_api_strip_control_chars(text), target)
	return parsed

/// Returns the duties the front desk holds, one per line with its target, or that there are none.
/datum/ai_api_tool/set_duties/proc/describe_duties(datum/ai_api_brain/ai/front_desk)
	if(!length(front_desk.duties))
		return "No standing duties are set."
	var/list/lines = list()
	for(var/datum/ai_api_duty/duty as anything in front_desk.duties)
		lines += "[duty.target]: [front_desk.escape_untrusted_text(duty.text, AI_API_PLANNER_LINK_MAX_DUTY_LENGTH)]"
	return "Standing duties: [lines.Join("; ")]. They show in the context of the front desk and of your synced cyborgs until you set new ones or the laws change."
