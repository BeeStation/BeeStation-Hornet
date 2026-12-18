/**
 * Machine broadcasts and station announcements for the AI.
 *
 * Players and Claude-played silicons are the only speakers worth an event, but some machines broadcast things the AI must know:
 * the robotics console reporting a stolen upload key, the supermatter reporting its integrity, a comms console alert.
 * A machine line is queued when a machine says it on a station radio channel (one the AI hears, so it already reached the station). Machines are chatty, so every
 * alert goes through a limiter: the same alert (numbers ignored) is queued once per window and the latest value replaces the
 * queued one, and one machine queues only a few different alerts per window.
 * Mobs without a player (NPCs, monkeys, bots) are never machine alerts.
 */

/// Absolute var paths so the brain base file does not need editing.
/// When the alert was last queued, by speaker and text.
/datum/ai_api_brain/silicon/var/list/machine_alert_times = list()
/// The queued event of that alert, so a repeat can replace it.
/datum/ai_api_brain/silicon/var/list/machine_alert_events = list()
/// By speaker: list(window start, alerts queued in the window).
/datum/ai_api_brain/silicon/var/list/machine_alert_counts = list()

/// Returns TRUE if the speaker is a machine that said this on a station radio channel, and so is worth an event.
/datum/ai_api_brain/silicon/proc/is_machine_broadcast(atom/movable/speaker, radio_freq)
	if(!radio_freq || !GLOB.reverseradiochannels["[radio_freq]"] || (radio_freq in list(FREQ_SYNDICATE, FREQ_UPLINK, FREQ_CTF_RED, FREQ_CTF_BLUE, FREQ_CENTCOM, FREQ_AI_PRIVATE)))
		return FALSE
	var/atom/movable/source = speaker.GetSource() || speaker
	return istype(source, /obj/machinery) && !is_chatty_machine(source)

/// Returns TRUE for machines that talk all the time about nothing the AI needs, like the arrivals announcer.
/datum/ai_api_brain/silicon/proc/is_chatty_machine(obj/machinery/source)
	return istype(source, /obj/machinery/announcement_system)

/// Returns the text with the numbers taken out, so "Integrity: 41%" and "Integrity: 40%" are the same alert.
/datum/ai_api_brain/silicon/proc/normalize_alert_text(raw_message)
	var/static/regex/numbers = regex(@"[0-9.%]+", "g")
	return lowertext(numbers.Replace("[raw_message]", ""))

/// Queues a machine's radio line, marked as coming from a machine, unless the limiter holds it back.
/datum/ai_api_brain/silicon/proc/queue_machine_radio(atom/movable/speaker, datum/language/message_language, raw_message, radio_freq)
	var/atom/movable/source = speaker.GetSource() || speaker
	var/event_text = build_machine_radio_event(speaker, message_language, raw_message, radio_freq)
	queue_limited_alert(REF(source), normalize_alert_text(raw_message), AI_API_EVENT_RADIO, event_text)

/// Describes a machine's radio line, for example: <radio channel="Common" speaker="robotics control console" machine="true">ALERT</radio>
/datum/ai_api_brain/silicon/proc/build_machine_radio_event(atom/movable/speaker, datum/language/message_language, raw_message, radio_freq)
	var/channel = escape_untrusted_text(get_radio_name(radio_freq), AI_API_SILICON_MAX_NAME_LENGTH)
	return "<radio channel=\"[channel]\" speaker=\"[get_speaker_name(speaker)]\" machine=\"true\"[get_language_attributes(speaker, message_language)]>[get_heard_text(speaker, message_language, raw_message)]</radio>"

/**
 * Queues an alert unless the limiter holds it back.
 *
 * A repeat inside the window replaces the queued alert with the latest one (or is dropped when the earlier one was already read).
 * A machine that already queued AI_API_SILICON_MACHINE_ALERT_BURST different alerts in the window is held back.
 */
/datum/ai_api_brain/silicon/proc/queue_limited_alert(speaker_key, text_key, kind, event_text)
	prune_machine_alerts()
	var/alert_key = "[speaker_key]|[text_key]"
	if(!isnull(machine_alert_times[alert_key]))
		var/datum/ai_api_event/earlier = machine_alert_events[alert_key]
		if(!earlier || !(earlier in events))
			return
		events -= earlier
		queue_and_remember(alert_key, kind, event_text)
		return
	var/list/burst = machine_alert_counts[speaker_key]
	if(burst)
		if(burst[2] >= AI_API_SILICON_MACHINE_ALERT_BURST)
			return
		burst[2]++
	else
		machine_alert_counts[speaker_key] = list(world.time, 1)
	machine_alert_times[alert_key] = world.time
	queue_and_remember(alert_key, kind, event_text)

/// Queues the event and remembers it under the key.
/datum/ai_api_brain/silicon/proc/queue_and_remember(alert_key, kind, event_text)
	queue_event(kind, event_text)
	machine_alert_events[alert_key] = length(events) ? events[length(events)] : null

/// Forgets the alerts and bursts whose window ended.
/datum/ai_api_brain/silicon/proc/prune_machine_alerts()
	for(var/alert_key in machine_alert_times)
		if(world.time - machine_alert_times[alert_key] >= AI_API_SILICON_MACHINE_ALERT_WINDOW)
			machine_alert_times -= alert_key
			machine_alert_events -= alert_key
	for(var/speaker_key in machine_alert_counts)
		var/list/burst = machine_alert_counts[speaker_key]
		if(world.time - burst[1] >= AI_API_SILICON_MACHINE_ALERT_WINDOW)
			machine_alert_counts -= speaker_key

// Station-wide announcements (priority_announce, minor_announce, level_announce) are only sent to the player list, which holds no clientless AI.

/// Gives every Claude AI brain a station-wide announcement, and every cyborg brain the security level and shuttle ones. Called by the announcement procs.
/proc/ai_api_relay_announcement(title, text)
	for(var/datum/ai_api_brain/ai/brain in SSai_api.brains)
		brain.hear_announcement(title, text)
	for(var/datum/ai_api_brain/cyborg/borg_brain in SSai_api.brains)
		borg_brain.hear_station_news(title, text) // Level and shuttle news only.

/// Queues a station announcement, for example: <announcement title="Priority Announcement">Text</announcement>
/datum/ai_api_brain/ai/proc/hear_announcement(title, text)
	if(!pawn || !can_act() || !length("[text]"))
		return
	var/event_text = "<announcement title=\"[escape_untrusted_text(title, AI_API_SILICON_MAX_ANNOUNCE_TITLE_LENGTH)]\">[escape_untrusted_text(text, AI_API_SILICON_MAX_HEARD_LENGTH)]</announcement>"
	queue_limited_alert("announcement", normalize_alert_text("[title][text]"), AI_API_EVENT_ANNOUNCEMENT, event_text)
