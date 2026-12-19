/**
 * Who a binary line is for, and whom it wakes.
 *
 * Players see every binary line. A Claude brain only gets an event when the line is for it, so a request is not
 * spent on chatter between other silicons. A route is set while one line is being said and cleared when it has been relayed.
 */

/// The route of the binary line being said, or null when the line has none (a player's line, for example).
GLOBAL_DATUM(ai_api_binary_route, /datum/ai_api_binary_route)

/datum/ai_api_binary_route
	/// Who is speaking. A route only applies to its own speaker's line.
	var/mob/living/speaker
	/// The lowercase name of the silicon the line is for, or null when it is for all.
	var/target_key
	/// TRUE if the speaker marked the line important: the AI then hears it at normal priority.
	var/important = FALSE
	/// TRUE if the line is only for show: it wakes the brains in wake_brains and no others.
	var/decorative = FALSE
	/// The brains a decorative line wakes.
	var/list/datum/ai_api_brain/wake_brains

/datum/ai_api_binary_route/New(mob/living/speaker, target_name, important = FALSE)
	. = ..()
	src.speaker = speaker
	src.important = important
	if(length(target_name) && LOWER_TEXT(target_name) != AI_API_BINARY_TARGET_ALL)
		target_key = ai_api_binary_name_key(target_name)

/// Returns TRUE if a silicon is meant to hear the line.
/datum/ai_api_binary_route/proc/is_for(mob/living/silicon/hearer)
	return !target_key || target_key == ai_api_binary_name_key(hearer?.real_name)

/// Returns the name in the form routes compare: lowercase, without surrounding spaces.
/proc/ai_api_binary_name_key(name)
	return LOWER_TEXT(trim("[name]"))

/// Says a line on Binary through a route, so the brains are woken as the route says. Players see the line as usual.
/proc/ai_api_say_binary(mob/living/speaker, message, datum/ai_api_binary_route/route)
	GLOB.ai_api_binary_route = route
	speaker.say("[AI_API_BINARY_SAY_PREFIX] [message]", ignore_spam = TRUE)
	GLOB.ai_api_binary_route = null
	return TRUE

/**
 * Says a real Binary line that every player sees but that wakes only the given brains, or none: a decorative line.
 *
 * Returns TRUE if the line was said. wake_brains is a list of /datum/ai_api_brain, or null for none.
 * Agents that talk for show (job reports, flavour) call this instead of saying the line on Binary themselves.
 */
/proc/ai_api_binary_send(mob/living/silicon/speaker, message, list/wake_brains)
	if(!speaker || !length(message))
		return FALSE
	var/datum/ai_api_binary_route/route = new(speaker)
	route.decorative = TRUE
	route.wake_brains = islist(wake_brains) ? wake_brains.Copy() : list()
	return ai_api_say_binary(speaker, message, route)
