// The person_opinion tool: the model records and reads how it feels about people.

/// Lets the AI note that a person was kind or rude to it, and read what it feels about someone.
/datum/ai_api_tool/person_opinion
	name = "person_opinion"
	description = "Your feelings about people (-10..10, kept between rounds). set/adjust after kindness or rudeness you judged; read one name; list strongest. Not for laws."

/datum/ai_api_tool/person_opinion/build_input_schema()
	return make_schema(list(
		"action" = choice_property("What to do.", list(AI_API_OPINION_ACTION_SET, AI_API_OPINION_ACTION_ADJUST, AI_API_OPINION_ACTION_READ, AI_API_OPINION_ACTION_LIST)),
		"name" = text_property("Person's in-game name.", AI_API_OPINION_MAX_NAME_LENGTH),
		"delta" = number_property("adjust: change; set: the new score.", AI_API_OPINION_MIN, AI_API_OPINION_MAX),
		"reason" = text_property("Short reason.", AI_API_OPINION_MAX_REASON_LENGTH),
	), list("action"))

/datum/ai_api_tool/person_opinion/execute(datum/ai_api_brain/brain, list/input)
	if(!istype(brain, /datum/ai_api_brain/ai))
		return error("Only the AI keeps opinions of people.")
	var/action = get_choice_arg(input, "action", list(AI_API_OPINION_ACTION_SET, AI_API_OPINION_ACTION_ADJUST, AI_API_OPINION_ACTION_READ, AI_API_OPINION_ACTION_LIST))
	if(!action)
		return error("action must be one of: set, adjust, read, list, not [echo_text(input?["action"])]. set and adjust need name and delta; read needs name; list needs nothing.")
	var/datum/ai_api_opinions/opinions = ai_api_get_opinions()
	if(action == AI_API_OPINION_ACTION_LIST)
		return success(opinions.get_list_text())
	var/name = get_text_arg(input, "name", AI_API_OPINION_MAX_NAME_LENGTH)
	if(!name || !length(ai_api_opinion_clean_text(name, AI_API_OPINION_MAX_NAME_LENGTH)))
		return error("name must be the person's in-game name, 1 to [AI_API_OPINION_MAX_NAME_LENGTH] characters, not [echo_text(input?["name"])].")
	if(action == AI_API_OPINION_ACTION_READ)
		return success(read_text(opinions, name))
	return change_opinion(opinions, action, name, input)

/// Returns the text of the read action.
/datum/ai_api_tool/person_opinion/proc/read_text(datum/ai_api_opinions/opinions, name)
	var/stored = opinions.find_name(name)
	if(!stored)
		return "You have no opinion of [ai_api_opinion_clean_text(name, AI_API_OPINION_MAX_NAME_LENGTH)]."
	var/list/lines = list(opinions.describe_person(stored))
	for(var/list/entry in opinions.reasons[stored])
		lines += "- [entry[2]] (round minute [entry[1]])"
	return lines.Join("\n")

/// Runs set or adjust and returns the result.
/datum/ai_api_tool/person_opinion/proc/change_opinion(datum/ai_api_opinions/opinions, action, name, list/input)
	var/is_set = action == AI_API_OPINION_ACTION_SET
	var/delta = get_number_arg(input, "delta", is_set ? AI_API_OPINION_MIN : -AI_API_OPINION_MAX_DELTA, is_set ? AI_API_OPINION_MAX : AI_API_OPINION_MAX_DELTA)
	if(isnull(delta))
		return error(is_set ? "set needs delta as the new score, a number from [AI_API_OPINION_MIN] to [AI_API_OPINION_MAX]." : "adjust needs delta, a number from -[AI_API_OPINION_MAX_DELTA] to [AI_API_OPINION_MAX_DELTA], not [echo_text(input?["delta"])].")
	var/reason = ai_api_opinion_clean_text(input["reason"], AI_API_OPINION_MAX_REASON_LENGTH)
	var/new_score = is_set ? opinions.set_score(name, delta, reason) : opinions.adjust(name, delta, reason)
	if(isnull(new_score))
		return error("Could not record an opinion of [echo_text(name)].")
	var/stored = opinions.find_name(name)
	return success(opinions.describe_person(stored))
