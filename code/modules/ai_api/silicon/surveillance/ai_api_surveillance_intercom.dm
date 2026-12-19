/**
 * Listening through intercoms.
 *
 * An intercom with its microphone on hears the speech around it. While the AI taps an intercom, what that intercom
 * hears reaches the brain as a speech event that names the intercom and its area. Only the radio's own procs change the
 * intercom, and what the microphone picks up is also broadcast on the intercom's frequency, as for any player.
 */

/// What the AI taps: label to a list of the intercom and whether its microphone and speaker were on before. Lazy.
/datum/ai_api_brain/ai/var/list/tapped_intercoms

/// Returns the label of the tapped intercom, or null if it is not tapped.
/datum/ai_api_brain/ai/proc/get_tap_label(obj/item/radio/intercom/intercom)
	for(var/label in tapped_intercoms)
		var/list/tap = tapped_intercoms[label]
		if(tap[AI_API_TAP_INTERCOM] == intercom)
			return label
	return null

/**
 * Starts listening through the intercom and remembers how its microphone, speaker and frequency were. Returns the label.
 *
 * Stealth tunes it to AI Private with the speaker off, so only silicons on AI Private hear what the microphone picks up. Without stealth the microphone and speaker are both on and the frequency stays.
 */
/datum/ai_api_brain/ai/proc/tap_intercom(obj/item/radio/intercom/intercom, label, stealth = FALSE)
	LAZYSET(tapped_intercoms, label, list(intercom, intercom.get_broadcasting(), intercom.get_listening(), intercom.get_frequency(), stealth))
	RegisterSignal(intercom, COMSIG_MOVABLE_HEAR, PROC_REF(on_intercom_hear))
	RegisterSignal(intercom, COMSIG_QDELETING, PROC_REF(on_tapped_intercom_deleted))
	if(stealth)
		intercom.set_frequency(FREQ_AI_PRIVATE)
	intercom.set_broadcasting(TRUE)
	intercom.set_listening(!stealth)
	return label

/// Stops listening through the labelled intercom and puts its microphone and speaker back as they were.
/datum/ai_api_brain/ai/proc/untap_intercom(label)
	var/list/tap = tapped_intercoms?[label]
	if(!tap)
		return
	var/obj/item/radio/intercom/intercom = tap[AI_API_TAP_INTERCOM]
	UnregisterSignal(intercom, list(COMSIG_MOVABLE_HEAR, COMSIG_QDELETING))
	intercom.set_frequency(tap[AI_API_TAP_WAS_FREQUENCY])
	intercom.set_broadcasting(tap[AI_API_TAP_WAS_BROADCASTING])
	intercom.set_listening(tap[AI_API_TAP_WAS_LISTENING])
	LAZYREMOVE(tapped_intercoms, label)

/// Stops listening through every intercom. Call it when the brain lets go of its body.
/datum/ai_api_brain/ai/proc/clear_intercom_taps()
	if(!length(tapped_intercoms))
		return
	for(var/label in tapped_intercoms.Copy())
		untap_intercom(label)

/// Forgets an intercom that was destroyed.
/datum/ai_api_brain/ai/proc/on_tapped_intercom_deleted(obj/item/radio/intercom/source)
	SIGNAL_HANDLER
	var/label = get_tap_label(source)
	if(label)
		LAZYREMOVE(tapped_intercoms, label)

/// Queues a speech event when a tapped intercom hears a player.
/datum/ai_api_brain/ai/proc/on_intercom_hear(obj/item/radio/intercom/source, list/hearing_args)
	SIGNAL_HANDLER
	if(!pawn || !can_act() || length(hearing_args) < HEARING_RADIO_FREQ || !source.is_on() || !source.get_broadcasting())
		return
	var/atom/movable/speaker = hearing_args[HEARING_SPEAKER]
	if(!speaker || hearing_args[HEARING_RADIO_FREQ] || get_dist(source, speaker) > source.canhear_range)
		return
	// The AI already hears speech near its core on its own.
	if(is_own_speech(speaker) || !is_worth_hearing(speaker) || get_dist(speaker, pawn) <= AI_API_SILICON_NEARBY_RANGE)
		return
	queue_heard_event(AI_API_EVENT_SPEECH, build_intercom_event(source, speaker, hearing_args[HEARING_LANGUAGE], hearing_args[HEARING_RAW_MESSAGE]))

/// Describes speech heard through an intercom, for example: <speech via="intercom" intercom="Intercom in Bridge" speaker="Bob" area="Bridge">Hello</speech>
/datum/ai_api_brain/ai/proc/build_intercom_event(obj/item/radio/intercom/intercom, atom/movable/speaker, datum/language/message_language, raw_message)
	var/area/intercom_area = get_area(intercom)
	var/label = escape_untrusted_text(get_tap_label(intercom) || intercom.name, AI_API_SILICON_MAX_NAME_LENGTH)
	var/area_name = escape_untrusted_text(intercom_area?.name || AI_API_SILICON_UNKNOWN_SPEAKER, AI_API_SILICON_MAX_NAME_LENGTH)
	return "<speech via=\"intercom\" intercom=\"[label]\" speaker=\"[get_speaker_name(speaker)]\" area=\"[area_name]\"[get_language_attributes(speaker, message_language)][get_mention_attribute(raw_message)]>[get_heard_text(speaker, message_language, raw_message)]</speech>"

/// Returns TRUE if the speaker is within earshot of an intercom tapped in stealth. Its speech arrives on AI Private too, but is already reported by the tap, with the intercom's place.
/datum/ai_api_brain/ai/proc/is_covered_by_stealth_tap(atom/movable/speaker)
	var/atom/movable/source = speaker.GetSource() || speaker
	for(var/label in tapped_intercoms)
		var/list/tap = tapped_intercoms[label]
		var/obj/item/radio/intercom/intercom = tap[AI_API_TAP_INTERCOM]
		if(tap[AI_API_TAP_STEALTH] && intercom.is_on() && get_dist(intercom, source) <= intercom.canhear_range)
			return TRUE
	return FALSE
