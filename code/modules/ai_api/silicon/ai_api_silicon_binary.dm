/**
 * Binary talk for the Claude-controlled AI and cyborgs.
 *
 * Binary is the silicon-only channel (say prefix :b). A clientless mob is not in the player list that robot_talk()
 * sends to, so robot_talk() calls ai_api_relay_binary() and every silicon brain gets the line as an event.
 * Binary is hidden from the crew but not from every silicon: another AI, its cyborgs, pAIs, emagged or rogue
 * cyborgs and anyone with a binary implant hear it too, so each event says how the speaker relates to the hearer.
 */

/// Gives every Claude silicon brain a binary line that the speaker just said.
/proc/ai_api_relay_binary(mob/living/speaker, raw_message)
	for(var/datum/ai_api_brain/silicon/brain as anything in SSai_api.brains)
		brain.hear_binary(speaker, raw_message)

/// Turns a binary line into an event for this brain, or drops it when it does not concern it.
/datum/ai_api_brain/silicon/proc/hear_binary(mob/living/speaker, raw_message)
	if(!pawn || !speaker || !can_act() || !pawn.binarycheck())
		return
	if(is_own_speech(speaker) || !is_worth_hearing(speaker))
		return
	if(!wants_binary_line(speaker, raw_message))
		return
	queue_heard_event(AI_API_EVENT_RADIO, build_binary_event(speaker, raw_message))

/// Returns TRUE if this brain wants to hear the line. Every line by default.
/datum/ai_api_brain/silicon/proc/wants_binary_line(mob/living/speaker, raw_message)
	return TRUE

/// Describes a binary line, for example: <binary speaker="Unit 3" link="your Claude cyborg">On my way.</binary>
/datum/ai_api_brain/silicon/proc/build_binary_event(mob/living/speaker, raw_message)
	var/text = escape_untrusted_text(raw_message, AI_API_SILICON_MAX_HEARD_LENGTH)
	return "<binary speaker=\"[get_speaker_name(speaker)]\" link=\"[get_binary_link(speaker)]\"[get_mention_attribute(raw_message)]>[text]</binary>"

/// Returns how the speaker relates to this brain's silicon. Another silicon is not linked to it unless a subtype knows better.
/datum/ai_api_brain/silicon/proc/get_binary_link(mob/living/speaker)
	if(!issilicon(speaker))
		return AI_API_BINARY_LINK_NOT_SILICON
	return AI_API_BINARY_LINK_OTHER_SILICON

/datum/ai_api_brain/ai/get_binary_link(mob/living/speaker)
	if(!iscyborg(speaker))
		return ..()
	var/mob/living/silicon/robot/robot_speaker = speaker
	if(!pawn || robot_speaker.connected_ai != pawn)
		return ..()
	return robot_speaker.get_ai_api_brain() ? AI_API_BINARY_LINK_OWN_CLAUDE_CYBORG : AI_API_BINARY_LINK_OWN_CYBORG

/datum/ai_api_brain/cyborg/get_binary_link(mob/living/speaker)
	var/mob/living/silicon/robot/robot_pawn = pawn
	var/mob/living/silicon/ai/connected_ai = robot_pawn?.connected_ai
	if(!connected_ai || !issilicon(speaker))
		return ..()
	if(speaker == connected_ai)
		return AI_API_BINARY_LINK_OWN_AI
	if(iscyborg(speaker))
		var/mob/living/silicon/robot/robot_speaker = speaker
		if(robot_speaker.connected_ai == connected_ai)
			return AI_API_BINARY_LINK_FELLOW_CYBORG
	return ..()
