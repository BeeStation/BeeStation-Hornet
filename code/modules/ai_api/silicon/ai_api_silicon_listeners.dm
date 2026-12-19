/**
 * Active listeners.
 *
 * Someone who mentions the silicon, or whom it talks to, is likely to answer, so their radio is heard at normal
 * priority for AI_API_LISTENER_DURATION. Everyone else on the radio is heard at low priority. The model can also add and drop listeners.
 */

/datum/ai_api_brain/silicon
	/// Lowercase names of the active listeners, each with the REALTIMEOFDAY at which it stops counting.
	var/list/listeners = list()

/// Returns the key a person is stored under: the lowercase name.
/datum/ai_api_brain/silicon/proc/get_listener_key(name)
	return LOWER_TEXT(trim(copytext("[name]", 1, AI_API_MAX_LISTENER_NAME_LENGTH + 1)))

/// Makes the named person an active listener, or extends their time. Returns FALSE if the name is empty or the list is full.
/datum/ai_api_brain/silicon/proc/add_listener(name)
	var/key = get_listener_key(name)
	if(!length(key))
		return FALSE
	prune_listeners()
	if(!(key in listeners) && length(listeners) >= AI_API_MAX_LISTENERS)
		return FALSE
	listeners[key] = REALTIMEOFDAY + AI_API_LISTENER_DURATION
	return TRUE

/// Stops the named person counting as a listener. Returns TRUE if they were one.
/datum/ai_api_brain/silicon/proc/drop_listener(name)
	var/key = get_listener_key(name)
	if(!(key in listeners))
		return FALSE
	listeners -= key
	return TRUE

/// Returns TRUE if the named person is an active listener now.
/datum/ai_api_brain/silicon/proc/is_listener(name)
	var/key = get_listener_key(name)
	return (key in listeners) && listeners[key] > REALTIMEOFDAY

/// Forgets the listeners whose time is up.
/datum/ai_api_brain/silicon/proc/prune_listeners()
	for(var/key in listeners.Copy())
		if(listeners[key] <= REALTIMEOFDAY)
			listeners -= key

/// Returns the names of the active listeners, with the seconds each has left.
/datum/ai_api_brain/silicon/proc/get_listener_lines()
	prune_listeners()
	var/list/lines = list()
	for(var/key in listeners)
		lines += "[escape_untrusted_text(key, AI_API_MAX_LISTENER_NAME_LENGTH)] ([round((listeners[key] - REALTIMEOFDAY) / (1 SECONDS))]s)"
	return lines

/// Context section: who the silicon is in conversation with, or an empty text.
/datum/ai_api_brain/silicon/proc/get_listeners_section()
	var/list/lines = get_listener_lines()
	if(!length(lines))
		return ""
	return "Active listeners (their radio reaches you at once): [lines.Join(", ")]."

/// Makes everyone whose name the text contains an active listener. Called with what the silicon said.
/datum/ai_api_brain/silicon/proc/note_addressed_people(text)
	var/list/words = split_into_words(text)
	if(!length(words))
		return
	for(var/mob/living/person in GLOB.player_list)
		if(person == pawn || !person.real_name || !is_named_in(person, words))
			continue
		add_listener(person.real_name)

/// Returns TRUE if a whole word of the person's name, long enough to be a name, is among the words.
/datum/ai_api_brain/silicon/proc/is_named_in(mob/living/person, list/words)
	for(var/name_word in split_into_words(person.real_name))
		if(length(name_word) >= AI_API_SURVEILLANCE_MIN_NAME_WORD && !isnum(text2num(name_word)) && (name_word in words))
			return TRUE
	return FALSE

/// Queues something heard, at the priority its speaker earns: a mention is urgent, an active listener is normal and anyone else is low.
/datum/ai_api_brain/silicon/proc/queue_heard_line(kind, event_text, priority)
	var/list/before = events.Copy()
	queue_heard_event(kind, event_text)
	for(var/datum/ai_api_event/queued as anything in events)
		if(!(queued in before))
			queued.priority = min(queued.priority, priority) // A mention was already marked urgent.
			return

/// Returns the priority of a line a speaker said on the radio: normal when they are an active listener, low otherwise.
/datum/ai_api_brain/silicon/proc/get_radio_priority(atom/movable/speaker)
	return is_listener(speaker.get_voice()) ? AI_API_PRIORITY_NORMAL : AI_API_PRIORITY_LOW

/// Radio the brain did not hear from a person, such as machine alerts, and unimportant cyborg reports are low priority.
/datum/ai_api_brain/silicon/get_event_priority(kind, list/data)
	. = ..()
	if(. != AI_API_PRIORITY_NORMAL)
		return
	if(kind == AI_API_EVENT_RADIO || (kind == AI_API_EVENT_BORG_REPORT && !data?["important"]))
		return AI_API_PRIORITY_LOW
