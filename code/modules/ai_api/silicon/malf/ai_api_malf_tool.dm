/**
 * Base of the malfunction tools.
 *
 * The tools are always offered so the tool list never changes and the prompt cache stays valid.
 * They refuse to act unless the AI really is a malfunctioning AI.
 */
/datum/ai_api_tool/malf

/datum/ai_api_tool/malf/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = brain?.pawn
	var/datum/antagonist/malf_ai/malf = ai_api_get_malf_datum(ai)
	if(!malf)
		return error(is_shunted_malf(ai) ? AI_API_MALF_SHUNTED_ERROR : AI_API_MALF_NOT_MALF_ERROR)
	return execute_malf(brain, ai, input)

/// Runs the tool for a verified malfunctioning AI. Subtypes override this instead of execute().
/datum/ai_api_tool/malf/proc/execute_malf(datum/ai_api_brain/brain, mob/living/silicon/ai/ai, list/input)
	return error("This tool is not implemented.")

/// Returns TRUE for a malfunctioning AI that is shunted into an APC: its copy has no module picker, so the other malf tools wait.
/datum/ai_api_tool/malf/proc/is_shunted_malf(mob/living/silicon/ai/ai)
	return istype(ai) && ai.parent && ai.mind?.has_antag_datum(/datum/antagonist/malf_ai)
