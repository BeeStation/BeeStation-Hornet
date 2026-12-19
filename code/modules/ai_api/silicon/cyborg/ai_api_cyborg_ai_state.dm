/**
 * The AI's view of its cyborgs, one short line each, in the state block next to the laws.
 *
 * The AI forgot its cyborgs between turns, so each request reminds it who they are and what they do. A cyborg with no
 * Claude brain is shown as player-controlled.
 */

/// Returns one line per linked cyborg, or "" when the AI has none.
/datum/ai_api_brain/ai/proc/get_cyborg_state_section()
	var/mob/living/silicon/ai/ai_pawn = pawn
	var/list/cyborgs = list()
	if(ai_pawn)
		for(var/mob/living/silicon/robot/linked_cyborg as anything in ai_pawn.connected_robots) // Not +=: adding a null list would add a null entry.
			if(!QDELETED(linked_cyborg))
				cyborgs += linked_cyborg
		cyborgs += get_unlinked_known_cyborgs()
	if(!length(cyborgs))
		return ""
	var/list/lines = list()
	var/any_idle = FALSE
	var/any_order = FALSE
	for(var/mob/living/silicon/robot/cyborg as anything in cyborgs)
		var/datum/ai_api_brain/cyborg/cyborg_brain = cyborg.ai_api_brain
		if(cyborg_brain?.last_order_time)
			any_order = TRUE
		if(cyborg_brain?.idle_since)
			any_idle = TRUE
		if(length(lines) < AI_API_CYBORG_STATE_MAX_LISTED)
			lines += describe_cyborg_state(cyborg, cyborg_brain)
	if(any_idle && !any_order)
		lines += AI_API_CYBORG_NUDGE_TEXT
	return "[AI_API_CYBORG_STATE_HEADER]\n[lines.Join("\n")]"

/// Returns the state line of one cyborg: name, model, area, health if hurt, and what it does.
/datum/ai_api_brain/ai/proc/describe_cyborg_state(mob/living/silicon/robot/cyborg, datum/ai_api_brain/cyborg/cyborg_brain)
	var/list/parts = list(
		cyborg.model ? escape_untrusted_text(cyborg.model.name, AI_API_SILICON_MAX_NAME_LENGTH) : "no model",
		escape_untrusted_text(get_area_name(cyborg, TRUE), AI_API_SILICON_MAX_NAME_LENGTH),
	)
	var/health_percent = cyborg.maxHealth ? round(100 * cyborg.health / cyborg.maxHealth) : 0
	if(health_percent < AI_API_CYBORG_STATE_HEALTHY_PERCENT)
		parts += "health [health_percent]%"
	if(cyborg.lockcharge)
		parts += "locked down"
	parts += get_cyborg_activity(cyborg, cyborg_brain)
	if(is_cyborg_unlinked(cyborg))
		parts += AI_API_CYBORG_UNLINKED_MARK
	return "[escape_untrusted_text(cyborg.real_name, AI_API_SILICON_MAX_NAME_LENGTH)] ([get_cyborg_control_label(cyborg, cyborg_brain)]): [parts.Join(", ")]"

/// Returns what the cyborg is doing, in words for the AI.
/datum/ai_api_brain/ai/proc/get_cyborg_activity(mob/living/silicon/robot/cyborg, datum/ai_api_brain/cyborg/cyborg_brain)
	if(cyborg.stat == DEAD)
		return "DEAD"
	if(cyborg.client)
		return "player-controlled"
	if(!cyborg_brain)
		return "no brain"
	return escape_untrusted_text(cyborg_brain.get_activity_text(), AI_API_CYBORG_STATE_MAX_TASK_LENGTH)

/// Returns "human" for a cyborg a player plays, whose job, rename, reflex and direct-order tools do not work, else "claude".
/datum/ai_api_brain/ai/proc/get_cyborg_control_label(mob/living/silicon/robot/cyborg, datum/ai_api_brain/cyborg/cyborg_brain)
	return (cyborg.client || !cyborg_brain) ? AI_API_CYBORG_LABEL_HUMAN : AI_API_CYBORG_LABEL_CLAUDE

/// Returns TRUE if the cyborg is not linked to this AI, or its laws no longer follow the AI's: it may be hacked.
/datum/ai_api_brain/ai/proc/is_cyborg_unlinked(mob/living/silicon/robot/cyborg)
	return cyborg.connected_ai != pawn || !cyborg.lawupdate

/// Returns the Claude cyborgs that were linked to this AI and no longer are, so the AI is told they may not follow it.
/datum/ai_api_brain/ai/proc/get_unlinked_known_cyborgs()
	var/list/unlinked = list()
	for(var/mob/living/silicon/robot/cyborg as anything in GLOB.cyborg_list)
		var/mob/living/silicon/ai/former_ai = cyborg.ai_api_brain?.known_ai_ref?.resolve()
		if(former_ai == pawn && cyborg.connected_ai != pawn)
			unlinked += cyborg
	return unlinked
