// Whether a cyborg follows the AI's laws, so the planner's orders and law guide reach only the cyborgs they are true for.

/// Returns a short fingerprint of the silicon's laws, zeroth law first. An AI with a law 0 meant for its cyborgs is fingerprinted by that law, which is what a lawsynced cyborg holds, so the two match.
/proc/ai_api_planner_link_law_hash(mob/living/silicon/silicon)
	if(!silicon)
		return ""
	silicon.laws_sanity_check()
	var/list/texts = ai_api_get_all_law_texts(silicon.laws)
	if(isAI(silicon) && silicon.laws.zeroth && silicon.laws.zeroth_borg)
		texts[1] = silicon.laws.zeroth_borg
	return md5(texts.Join("\n"))

/// Returns why the cyborg does not follow the AI's laws, or "" when it does: it must be linked to the AI, lawsynced and have its laws.
/proc/ai_api_planner_link_get_sync_problem(mob/living/silicon/ai/ai, mob/living/silicon/robot/cyborg)
	if(!ai || cyborg.connected_ai != ai || !cyborg.lawupdate)
		return AI_API_PLANNER_LINK_NOT_SYNCED
	if(ai_api_planner_link_law_hash(cyborg) != ai_api_planner_link_law_hash(ai))
		return AI_API_PLANNER_LINK_LAWS_DIFFER
	return ""

/// Returns why the planner's AI cannot give orders to the cyborg, or "" when it can: it must follow the AI's laws and be played by Claude.
/proc/ai_api_planner_link_get_refusal(mob/living/silicon/ai/ai, mob/living/silicon/robot/cyborg)
	var/problem = ai_api_planner_link_get_sync_problem(ai, cyborg)
	if(problem)
		return problem
	if(cyborg.client || !cyborg.ai_api_brain)
		return AI_API_PLANNER_LINK_NOT_CLAUDE
	return ""

/// Returns the cyborgs this AI is linked to, and the Claude cyborgs it used to be linked to: the ones the planner may name.
/datum/ai_api_brain/ai/proc/get_nameable_cyborgs()
	var/mob/living/silicon/ai/ai_pawn = pawn
	var/list/cyborgs = list()
	if(!istype(ai_pawn))
		return cyborgs
	for(var/mob/living/silicon/robot/linked as anything in ai_pawn.connected_robots)
		if(!QDELETED(linked))
			cyborgs += linked
	cyborgs |= get_unlinked_known_cyborgs()
	return cyborgs
