/**
 * Whom a Binary line can be addressed to, and how a name the model wrote is matched to a silicon.
 *
 * Models write the name loosely ("Claude" for "Claude Sonnet 5.5", "Forge" for "Forge-306"), so a name
 * matches exactly first, then by a prefix. A name that fits several silicons is never guessed.
 */

/// How many names an error lists before it says "and N more".
#define AI_API_BINARY_MAX_LISTED_NAMES 10

/// Returns the silicons a binary line can be addressed to as an assoc list of real name to list of other names that also match it. The speaker is left out.
/proc/ai_api_get_binary_targets(mob/living/silicon/speaker)
	var/list/targets = list()
	for(var/mob/living/silicon/silicon as anything in GLOB.silicon_mobs)
		if(silicon == speaker || !(isAI(silicon) || iscyborg(silicon)))
			continue
		targets[silicon.real_name] = ai_api_get_binary_aliases(silicon)
	return targets

/// Returns the other names a silicon answers to. The AI played by Claude also answers to the name of its model.
/proc/ai_api_get_binary_aliases(mob/living/silicon/silicon)
	var/list/aliases = list()
	if(isAI(silicon) && silicon.get_ai_api_brain())
		aliases += SSai_api.get_model_display_name(SSai_api.model)
	return aliases

/// Returns the names of targets that the text refers to: the one an exact match gives (a name, then another name), else every name that starts with the text. Case is ignored.
/proc/ai_api_match_binary_targets(list/targets, text)
	var/key = ai_api_binary_name_key(text)
	if(!length(key))
		return list()
	for(var/name in targets)
		if(ai_api_binary_name_key(name) == key)
			return list(name)
	for(var/name in targets)
		for(var/alias in targets[name])
			if(ai_api_binary_name_key(alias) == key)
				return list(name)
	var/list/matches = list()
	for(var/name in targets)
		if(ai_api_starts_with_key(name, key))
			matches |= name
			continue
		for(var/alias in targets[name])
			if(ai_api_starts_with_key(alias, key))
				matches |= name
	return matches

/// Returns TRUE if the name starts with the key, which is already in the form ai_api_binary_name_key() makes.
/proc/ai_api_starts_with_key(name, key)
	return findtext(ai_api_binary_name_key(name), key) == 1

/// Returns the names as text for an error, cut off after a few.
/proc/ai_api_describe_binary_names(list/names)
	var/list/shown = list()
	for(var/i in 1 to min(length(names), AI_API_BINARY_MAX_LISTED_NAMES))
		shown += names[i]
	var/more = length(names) - length(shown)
	return "[english_list(shown)][more > 0 ? " and [more] more" : ""]"

/// Returns the text of the problem with a binary line that has no valid to, listing who it can go to. echoed_target is the text the model wrote, already escaped, or null if it wrote none.
/proc/ai_api_describe_binary_target_problem(list/targets, echoed_target)
	var/names = length(targets) ? ai_api_describe_binary_names(assoc_to_keys(targets)) : "nobody else is online"
	if(isnull(echoed_target))
		return "Binary needs \"to\": a silicon's name ([names]), or \"[AI_API_BINARY_TARGET_ALL]\" only to tell every silicon the same thing. Say who the line is for so only they are woken."
	return "No silicon matches [echoed_target] as \"to\". Use a name or the start of one: [names]; or \"[AI_API_BINARY_TARGET_ALL]\" only to tell every silicon the same thing."

#undef AI_API_BINARY_MAX_LISTED_NAMES
