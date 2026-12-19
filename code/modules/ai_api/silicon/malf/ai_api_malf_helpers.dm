/// Returns the malfunction antagonist datum of an AI that is a malf AI with a module picker, otherwise null.
/proc/ai_api_get_malf_datum(mob/living/silicon/ai/ai)
	if(!istype(ai) || !ai.mind || !ai.malf_picker)
		return null
	return ai.mind.has_antag_datum(/datum/antagonist/malf_ai)

/// Returns the index in names of the entry that wanted names: an exact match first, then a single partial match. Returns 0 if there is none or it is ambiguous.
/proc/ai_api_match_name(list/names, wanted)
	var/lowered = LOWER_TEXT(wanted)
	var/partial_index = 0
	var/partial_count = 0
	for(var/index in 1 to length(names))
		var/candidate = LOWER_TEXT(names[index])
		if(candidate == lowered)
			return index
		if(findtext(candidate, lowered))
			partial_index = index
			partial_count++
	return partial_count == 1 ? partial_index : 0

/// Returns a short comma separated sample of names for error messages.
/proc/ai_api_name_suggestions(list/names)
	var/list/sample = list()
	for(var/index in 1 to min(length(names), AI_API_MALF_MAX_SUGGESTIONS))
		sample += names[index]
	return length(sample) ? sample.Join(", ") : "none"

/// Returns the modules the picker still offers, as a list of /datum/ai_module in the picker's category order.
/proc/ai_api_get_buyable_modules(datum/module_picker/picker)
	var/list/modules = list()
	for(var/category in picker.possible_modules)
		for(var/key in picker.possible_modules[category])
			modules += picker.possible_modules[category][key]
	return modules

/// Returns the active abilities the AI owns, as a list of /datum/action/innate/ai.
/proc/ai_api_get_owned_abilities(mob/living/silicon/ai/ai)
	var/list/abilities = list()
	for(var/datum/action/innate/ai/ability in ai.actions)
		abilities += ability
	return abilities

/// Returns the names of the given actions or modules, in order.
/proc/ai_api_get_names(list/things)
	var/list/names = list()
	for(var/datum/thing as anything in things)
		names += "[thing.vars["name"]]"
	return names

/// Returns the uses left of an ability as text, "unlimited" when it has none to spend.
/proc/ai_api_describe_uses(datum/action/innate/ai/ability)
	return ability.uses ? "[ability.uses] uses left" : "unlimited"

/// Returns the seconds until the AI can use another malf ability, 0 if it can use one now.
/proc/ai_api_get_malf_cooldown_seconds(mob/living/silicon/ai/ai)
	return round(COOLDOWN_TIMELEFT(ai, malf_cooldown) / (1 SECONDS), 1)
