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

/// Returns the silicon brain (AI or cyborg) behind the given brain, or null if it is not playing a silicon.
/datum/ai_api_tool/silicon_speech/proc/get_silicon_brain(datum/ai_api_brain/brain)
	if(!istype(brain, /datum/ai_api_brain/silicon))
		return null
	var/datum/ai_api_brain/silicon/silicon_brain = brain
	if(!istype(silicon_brain.pawn, /mob/living/silicon))
		return null
	return silicon_brain

/// Returns the reason the silicon cannot speak right now, or null if it can.
/datum/ai_api_tool/silicon_speech/proc/get_speech_problem(mob/living/silicon/speaker)
	if(speaker.incapacitated)
		return "You are incapacitated (unpowered, stunned or shut down) and cannot speak. Wait until you recover."
	if(isAI(speaker) && CONFIG_GET(flag/silent_ai))
		return "This server does not allow AIs to speak, so no speech tool will work."
	return null

/// Returns the reason the silicon's radio cannot transmit right now, or null if it can.
/datum/ai_api_tool/silicon_speech/proc/get_radio_problem(mob/living/silicon/speaker)
	var/mob/living/silicon/ai/ai = speaker
	if(istype(ai))
		return ai.radio_enabled ? null : "Your radio transmitter is offline. Radio speech is impossible until it is switched back on."
	return speaker.radio?.is_on() ? null : "Your radio is switched off, so it cannot transmit. Radio speech is impossible until it is switched on."

/// Cuts the text to the normal say limit and removes characters that would change the channel or language it is said on.
/datum/ai_api_tool/silicon_speech/proc/clean_message(text)
	text = trim(copytext("[text]", 1, MAX_MESSAGE_LEN + 1))
	while(length(text) && findtext(AI_API_SILICON_SAY_PREFIX_CHARS, copytext(text, 1, 2)))
		text = trim(copytext(text, 2))
	return text

/// Records exactly what the silicon said, and where, in the activity log.
/datum/ai_api_tool/silicon_speech/proc/log_say(datum/ai_api_brain/brain, where, text)
	SSai_api.log_activity(brain.source_name, AI_API_ACTIVITY_SAY, "[where]: [text]")
