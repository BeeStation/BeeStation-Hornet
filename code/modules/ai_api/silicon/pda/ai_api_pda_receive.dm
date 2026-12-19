/**
 * PDA messages the AI and the Claude cyborgs receive.
 *
 * The game's messenger app calls ai_api_receive_pda() on the silicon that holds the tablet. The message becomes a pda event
 * with the sender's name and job and the text. The text is untrusted player input: it is escaped and cut like heard speech,
 * so it can neither close its tag nor start a fake line, and what it says is for the model to judge against its laws.
 * A message to the front desk goes to the AI's main brain, which routes it; a cyborg's goes to its own brain.
 */

/// Called by the game's messenger when a message reached this silicon's tablet. Nothing happens for a silicon nobody plays.
/mob/living/silicon/proc/ai_api_receive_pda(datum/signal/subspace/messaging/tablet_msg/signal)
	var/datum/ai_api_brain/silicon/silicon_brain = get_ai_api_brain()
	silicon_brain?.hear_pda_message(signal)

/// Turns a PDA message the silicon received into an event, and makes a person who wrote to it an active listener.
/datum/ai_api_brain/silicon/proc/hear_pda_message(datum/signal/subspace/messaging/tablet_msg/signal)
	if(!pawn || !can_act() || is_own_pda_message(signal))
		return
	var/raw_message = "[signal.data["message"]]"
	var/mob/living/sender = get_pda_sender(signal)
	var/for_everyone = length(signal.data["targets"]) > 1
	var/automated = !!signal.data["automated"]
	var/personal = !for_everyone && !automated
	var/request_attribute = personal && is_pda_request(sender, raw_message) ? AI_API_REQUEST_ATTRIBUTE : ""
	var/event_text = "<pda from=\"[escape_untrusted_text(signal.data["name"], AI_API_SILICON_MAX_NAME_LENGTH)]\" job=\"[escape_untrusted_text(signal.data["job"], AI_API_SILICON_MAX_NAME_LENGTH)]\"[for_everyone ? AI_API_PDA_EVERYONE_ATTRIBUTE : ""][automated ? AI_API_PDA_AUTOMATED_ATTRIBUTE : ""][personal ? get_mention_attribute(raw_message) : ""][request_attribute]>[escape_untrusted_text(raw_message, AI_API_SILICON_MAX_HEARD_LENGTH)]</pda>"
	if(personal && !issilicon(sender))
		add_listener(signal.data["name"])
	if(!personal)
		queue_event_with_priority(AI_API_EVENT_PDA, event_text, AI_API_PRIORITY_LOW)
		return
	queue_heard_line(AI_API_EVENT_PDA, event_text, AI_API_PRIORITY_NORMAL)

/// Returns TRUE if the message came from this silicon's own tablet.
/datum/ai_api_brain/silicon/proc/is_own_pda_message(datum/signal/subspace/messaging/tablet_msg/signal)
	var/mob/living/silicon/silicon_pawn = pawn
	return istype(silicon_pawn) && signal.source == silicon_pawn.modularInterface

/// Returns the living creature that holds the device the message came from, or null if the message came from a machine or a device nobody holds.
/datum/ai_api_brain/silicon/proc/get_pda_sender(datum/signal/subspace/messaging/tablet_msg/signal)
	var/obj/item/modular_computer/source = signal.source
	if(!istype(source))
		return null
	return get(source, /mob/living)

/// Returns TRUE if the message asks this silicon for something: it is from a person, and names the silicon or its role or calls for help. A silicon's message never is.
/datum/ai_api_brain/silicon/proc/is_pda_request(mob/living/sender, raw_message)
	if(sender && issilicon(sender))
		return FALSE
	return words_address_me(ai_api_request_words(raw_message)) || ai_api_is_help_call(raw_message)
