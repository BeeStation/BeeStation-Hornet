// The opinion_mark and opinion_list tools: the AI's two minds and its cyborgs mark people as liked or disliked and read who they like.

/// The opinions of a cyborg that has no AI played by Claude. Never saved.
/datum/ai_api_brain/cyborg/var/datum/ai_api_opinions/own_opinions

/// Returns TRUE if the cyborg's connected AI is played by Claude, so the AI's opinions are the ones that count.
/datum/ai_api_brain/cyborg/proc/has_claude_ai()
	var/mob/living/silicon/robot/robot_pawn = pawn
	return istype(robot_pawn) && robot_pawn.connected_ai?.ai_api_brain

/// Returns the opinions a brain reads and writes: the one store of the AI, which its cyborgs share, or the cyborg's own without an AI.
/proc/ai_api_opinion_store_of(datum/ai_api_brain/silicon/brain)
	RETURN_TYPE(/datum/ai_api_opinions)
	var/datum/ai_api_brain/cyborg/borg_brain = brain
	if(!istype(borg_brain) || borg_brain.has_claude_ai())
		return ai_api_get_opinions()
	if(!borg_brain.own_opinions)
		borg_brain.own_opinions = new /datum/ai_api_opinions
	return borg_brain.own_opinions

/// Returns the clean names a brain may mark: everyone in the crew records and the people it can see, without repeats.
/proc/ai_api_opinion_known_names(datum/ai_api_brain/silicon/brain)
	var/list/names = list()
	for(var/datum/record/crew/record as anything in GLOB.manifest?.general)
		ai_api_opinion_add_known_name(names, ai_api_opinion_clean_text(record.name, AI_API_OPINION_MAX_NAME_LENGTH))
	var/mob/living/silicon/ai/ai_pawn = brain.pawn
	var/atom/center = istype(ai_pawn) && ai_pawn.eyeobj ? ai_pawn.eyeobj : brain.pawn
	for(var/mob/living/carbon/human/person in view(AI_API_OPINION_NEARBY_RANGE, get_turf(center)))
		ai_api_opinion_add_known_name(names, ai_api_opinion_name_of(person))
	return names

/// Adds a name to the list unless it is empty or already there, ignoring case.
/proc/ai_api_opinion_add_known_name(list/names, name)
	if(!length(name))
		return
	for(var/known in names)
		if(LOWER_TEXT(known) == LOWER_TEXT(name))
			return
	names += name

/// Returns the known names that are the query, ignoring case, else the ones that contain it.
/proc/ai_api_opinion_match_names(list/names, query)
	var/lowered = LOWER_TEXT(ai_api_opinion_clean_text(query, AI_API_OPINION_MAX_NAME_LENGTH))
	var/list/contains = list()
	for(var/name in names)
		if(LOWER_TEXT(name) == lowered)
			return list(name)
		if(length(lowered) && findtext(LOWER_TEXT(name), lowered))
			contains += name
	return contains

/// Marks a person as liked or disliked by a fixed step, with a short reason.
/datum/ai_api_tool/opinion_mark
	name = "opinion_mark"
	description = "Mark a person liked or disliked: kind, helpful, rude, or pushing you to break laws. Small step, kept between rounds. Never changes laws."

/datum/ai_api_tool/opinion_mark/build_input_schema()
	return make_schema(list(
		"person" = text_property("Name from the crew records or someone you can see.", AI_API_OPINION_MAX_NAME_LENGTH),
		"feeling" = choice_property("like or dislike.", list(AI_API_OPINION_MARK_LIKE, AI_API_OPINION_MARK_DISLIKE)),
		"reason" = text_property("Why, in a few words.", AI_API_OPINION_MAX_REASON_LENGTH),
	), list("person", "feeling", "reason"))

/datum/ai_api_tool/opinion_mark/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	if(!istype(brain, /datum/ai_api_brain/silicon))
		return error("Only the AI and its cyborgs keep opinions of people.")
	var/feeling = get_choice_arg(input, "feeling", list(AI_API_OPINION_MARK_LIKE, AI_API_OPINION_MARK_DISLIKE))
	if(!feeling)
		return error("feeling must be like or dislike, not [echo_text(input?["feeling"])].")
	var/reason = get_text_arg(input, "reason", AI_API_OPINION_MAX_REASON_LENGTH)
	if(!reason || !length(ai_api_opinion_clean_text(reason, AI_API_OPINION_MAX_REASON_LENGTH)))
		return error("reason must be a few words, 1 to [AI_API_OPINION_MAX_REASON_LENGTH] characters, not [echo_text(input?["reason"])].")
	var/query = get_text_arg(input, "person", AI_API_OPINION_MAX_NAME_LENGTH)
	if(!query)
		return error("person must be a name from the crew records or someone you can see, 1 to [AI_API_OPINION_MAX_NAME_LENGTH] characters, not [echo_text(input?["person"])].")
	var/list/matches = ai_api_opinion_match_names(ai_api_opinion_known_names(brain), query)
	if(!length(matches))
		return error("Nobody you know is called [echo_text(query)]. Use a name from the crew records or someone you can see.")
	if(length(matches) > 1)
		return error("[echo_text(query)] matches several people: [english_list(matches)]. Use the full name.")
	var/datum/ai_api_opinions/opinions = ai_api_opinion_store_of(brain)
	var/change = feeling == AI_API_OPINION_MARK_LIKE ? AI_API_OPINION_MARK_STEP : -AI_API_OPINION_MARK_STEP
	opinions.adjust(matches[1], change, reason)
	return success("Marked: [opinions.describe_person(opinions.find_name(matches[1]))]")

/// Lists the people the AI likes most or least, with the latest reason.
/datum/ai_api_tool/opinion_list
	name = "opinion_list"
	description = "List who you like or dislike most, strongest first, with score and latest reason. Use when laws leave a choice open."

/datum/ai_api_tool/opinion_list/build_input_schema()
	return make_schema(list(
		"which" = choice_property("liked, disliked or all.", list(AI_API_OPINION_WHICH_LIKED, AI_API_OPINION_WHICH_DISLIKED, AI_API_OPINION_WHICH_ALL)),
		"count" = number_property("People per side, 1 to [AI_API_OPINION_LIST_MAX].", 1, AI_API_OPINION_LIST_MAX),
	), list("which"))

/datum/ai_api_tool/opinion_list/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	if(!istype(brain, /datum/ai_api_brain/silicon))
		return error("Only the AI and its cyborgs keep opinions of people.")
	var/which = get_choice_arg(input, "which", list(AI_API_OPINION_WHICH_LIKED, AI_API_OPINION_WHICH_DISLIKED, AI_API_OPINION_WHICH_ALL))
	if(!which)
		return error("which must be liked, disliked or all, not [echo_text(input?["which"])].")
	var/count = AI_API_OPINION_LIST_PER_SIDE
	if(!isnull(input["count"]))
		count = get_number_arg(input, "count", 1, AI_API_OPINION_LIST_MAX)
		if(isnull(count))
			return error("count must be a whole number from 1 to [AI_API_OPINION_LIST_MAX], not [echo_text(input["count"])].")
	return success(ai_api_opinion_store_of(brain).get_list_text(which, round(count)))
