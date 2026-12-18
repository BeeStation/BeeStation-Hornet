/**
 * Shared checks for the tools that make the AI speak.
 *
 * Not offered to the model itself, only its subtypes are.
 */
/datum/ai_api_tool/silicon_speech

/// Returns the AI brain behind the given brain, or null if it is not playing an AI.
/datum/ai_api_tool/silicon_speech/proc/get_ai_brain(datum/ai_api_brain/brain)
	if(!istype(brain, /datum/ai_api_brain/ai))
		return null
	var/datum/ai_api_brain/ai/ai_brain = brain
	if(!istype(ai_brain.pawn, /mob/living/silicon/ai))
		return null
	return ai_brain

/// Returns the reason the AI cannot speak right now, or null if it can.
/datum/ai_api_tool/silicon_speech/proc/get_speech_problem(mob/living/silicon/ai/ai)
	if(ai.incapacitated)
		return "You are incapacitated and cannot speak."
	if(CONFIG_GET(flag/silent_ai))
		return "This server does not allow AIs to speak."
	return null

/// Cuts the text to the normal say limit and removes characters that would change the channel or language it is said on.
/datum/ai_api_tool/silicon_speech/proc/clean_message(text)
	text = trim(copytext("[text]", 1, MAX_MESSAGE_LEN + 1))
	while(length(text) && findtext(AI_API_SILICON_SAY_PREFIX_CHARS, copytext(text, 1, 2)))
		text = trim(copytext(text, 2))
	return text

/// Records exactly what the AI said, and where, in the activity log.
/datum/ai_api_tool/silicon_speech/proc/log_say(datum/ai_api_brain/brain, where, text)
	SSai_api.log_activity(brain.source_name, AI_API_ACTIVITY_SAY, "[where]: [text]")
