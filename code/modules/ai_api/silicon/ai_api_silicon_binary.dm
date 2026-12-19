/**
 * Binary talk for the Claude-controlled AI and cyborgs.
 *
 * Binary is the silicon-only channel (say prefix :b). A clientless mob is not in the player list that robot_talk()
 * sends to, so robot_talk() calls ai_api_relay_binary() and every silicon brain gets the line as an event.
 * Binary is hidden from the crew but not from every silicon: another AI, its cyborgs, pAIs, emagged or rogue
 * cyborgs and anyone with a binary implant hear it too, so each event says how the speaker relates to the hearer.
 *
 * Players always see every line. Which brains are woken by it is decided by a route (see ai_api_binary_route.dm):
 * a line sent with say_radio is addressed to one silicon or to all, and a decorative line wakes only the brains listed.
 */

/// Gives every Claude silicon brain a binary line that the speaker just said, then forgets the route of the line.
/proc/ai_api_relay_binary(mob/living/speaker, raw_message)
	for(var/datum/ai_api_brain/silicon/brain as anything in SSai_api.brains)
		brain.hear_binary(speaker, raw_message)
	GLOB.ai_api_binary_route = null

/// Turns a binary line into an event for this brain, or drops it when it does not concern it.
/datum/ai_api_brain/silicon/proc/hear_binary(mob/living/speaker, raw_message)
	if(!pawn || !speaker || !can_act() || !pawn.binarycheck())
		return
	if(is_own_speech(speaker) || !is_worth_hearing(speaker))
		return
	var/priority = get_binary_wake_priority(speaker, raw_message, get_binary_route(speaker))
	if(isnull(priority))
		return
	raise_request_need(speaker, raw_message)
	queue_heard_line(AI_API_EVENT_RADIO, build_binary_event(speaker, raw_message), raise_for_request(speaker, raw_message, priority))

/// Returns the route of the line being said by the speaker, or null when it was not sent through say_radio or ai_api_binary_send().
/datum/ai_api_brain/silicon/proc/get_binary_route(mob/living/speaker)
	var/datum/ai_api_binary_route/route = GLOB.ai_api_binary_route
	return route?.speaker == speaker ? route : null

/// Returns the priority a binary line wakes this brain at, or null when it must not wake it.
/datum/ai_api_brain/silicon/proc/get_binary_wake_priority(mob/living/speaker, raw_message, datum/ai_api_binary_route/route)
	if(route?.decorative)
		return (src in route.wake_brains) ? AI_API_PRIORITY_NORMAL : null
	if(is_binary_order(speaker))
		return AI_API_PRIORITY_NORMAL
	if(!route)
		return wants_binary_line(speaker, raw_message) ? get_binary_priority(speaker, null) : null
	if(!route.is_for(pawn))
		return null
	return get_binary_priority(speaker, route)

/// Returns TRUE if the speaker is the silicon's own controller giving orders. Always wakes the brain. Cyborg brains override it.
/datum/ai_api_brain/silicon/proc/is_binary_order(mob/living/speaker)
	return FALSE

/// Returns the priority of a binary line that concerns this brain. route is null for a line that was not sent through say_radio.
/datum/ai_api_brain/silicon/proc/get_binary_priority(mob/living/speaker, datum/ai_api_binary_route/route)
	return AI_API_PRIORITY_NORMAL

/// Returns TRUE if this brain wants to hear a line that has no route. Every line by default.
/datum/ai_api_brain/silicon/proc/wants_binary_line(mob/living/speaker, raw_message)
	return TRUE

/// Describes a binary line, for example: <binary speaker="Unit 3" link="your Claude cyborg">On my way.</binary>
/datum/ai_api_brain/silicon/proc/build_binary_event(mob/living/speaker, raw_message)
	var/text = escape_untrusted_text(raw_message, AI_API_SILICON_MAX_HEARD_LENGTH)
	return "<binary speaker=\"[get_speaker_name(speaker)]\" link=\"[get_binary_link(speaker)]\"[get_mention_attribute(raw_message)][get_request_attribute(speaker, raw_message)]>[text]</binary>"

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

/// The AI only hears an unimportant report of a Claude cyborg at low priority. People and other silicons are answered normally.
/datum/ai_api_brain/ai/get_binary_priority(mob/living/speaker, datum/ai_api_binary_route/route)
	if(speaker.get_ai_api_brain() && !route?.important)
		return AI_API_PRIORITY_LOW
	return AI_API_PRIORITY_NORMAL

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

/// An order is a line from the linked AI. The cyborg brain knows better (is_order_from_linked_ai) once it is written; until then its connected AI counts.
/datum/ai_api_brain/cyborg/is_binary_order(mob/living/speaker)
	if(hascall(src, "is_order_from_linked_ai"))
		return call(src, "is_order_from_linked_ai")(speaker)
	var/mob/living/silicon/robot/robot_pawn = pawn
	return !!robot_pawn?.connected_ai && speaker == robot_pawn.connected_ai

/// A cyborg answers a person who is not a silicon, and a line meant for it by name. Chatter between silicons is low priority.
/datum/ai_api_brain/cyborg/get_binary_priority(mob/living/speaker, datum/ai_api_binary_route/route)
	if(route?.target_key || !issilicon(speaker))
		return AI_API_PRIORITY_NORMAL
	return AI_API_PRIORITY_LOW
