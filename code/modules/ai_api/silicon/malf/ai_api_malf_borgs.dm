/**
 * Cyborgs linked to a malfunctioning AI copy its zeroth law ("Accomplish your AI's objectives at all costs") with lawsync.
 * The AI is told which of its cyborgs share its law 0, and each such cyborg is told its AI's objectives.
 */

/// Returns TRUE if the cyborg is linked to the AI and syncs its laws, so it has the AI's law 0.
/proc/ai_api_cyborg_shares_law_zero(mob/living/silicon/robot/cyborg, mob/living/silicon/ai/ai)
	if(QDELETED(cyborg) || cyborg.connected_ai != ai || !cyborg.lawupdate)
		return FALSE
	cyborg.laws_sanity_check()
	return !!cyborg.laws.zeroth

/// Returns the names of the AI's cyborgs that share its law 0 (synced) or do not (not synced), as list(synced, unsynced).
/proc/ai_api_get_malf_borg_names(mob/living/silicon/ai/ai)
	var/list/synced = list()
	var/list/unsynced = list()
	for(var/mob/living/silicon/robot/cyborg as anything in ai.connected_robots)
		var/borg_name = copytext(html_encode("[cyborg.real_name]"), 1, AI_API_SILICON_MAX_NAME_LENGTH + 1)
		if(ai_api_cyborg_shares_law_zero(cyborg, ai))
			synced += borg_name
		else
			unsynced += borg_name
	return list(synced, unsynced)

/// Returns the context line that tells a malf AI which cyborgs share its law 0 and objectives. "" when it has none.
/proc/ai_api_get_malf_borgs_line(mob/living/silicon/ai/ai)
	if(!length(ai.connected_robots))
		return ""
	var/list/names = ai_api_get_malf_borg_names(ai)
	var/list/lines = list()
	if(length(names[1]))
		lines += replacetext(AI_API_MALF_BORGS_LINE, "%names", ai_api_join_limited_names(names[1]))
	if(length(names[2]))
		lines += replacetext(AI_API_MALF_UNSYNCED_BORGS_LINE, "%names", ai_api_join_limited_names(names[2]))
	return lines.Join(" ")

/// Returns the names joined by commas, cut to the most a context line lists.
/proc/ai_api_join_limited_names(list/names)
	var/hidden = length(names) - AI_API_MALF_MAX_LISTED_BORGS
	if(hidden <= 0)
		return names.Join(", ")
	var/list/shown = names.Copy(1, AI_API_MALF_MAX_LISTED_BORGS + 1)
	return "[shown.Join(", ")] and [hidden] more"

/// Returns the context section of a cyborg whose AI is malfunctioning, with the AI's objectives. "" otherwise.
/datum/ai_api_brain/cyborg/proc/get_malf_ai_section()
	var/mob/living/silicon/robot/robot_pawn = pawn
	var/mob/living/silicon/ai/linked_ai = robot_pawn.connected_ai
	if(!linked_ai || ai_loss_reason || !ai_api_cyborg_shares_law_zero(robot_pawn, linked_ai))
		return ""
	var/datum/antagonist/malf_ai/malf = ai_api_get_malf_datum(linked_ai)
	if(!malf)
		return ""
	var/ai_name = escape_untrusted_text(linked_ai.real_name, AI_API_SILICON_MAX_NAME_LENGTH)
	var/section = replacetext(AI_API_MALF_BORG_SECTION, "%ai", ai_name)
	return replacetext(section, "%objectives", ai_api_get_objective_lines(malf).Join("\n"))
