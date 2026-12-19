/**
 * How a cyborg gets its AI's law guide when it was not there to be sent it: it linked, got lawsynced or came back after it was written.
 *
 * Each brain tick the cyborg looks, at most once per AI_API_PLANNER_LINK_TICK_INTERVAL, at the guide its AI's front desk holds.
 * A guide the cyborg does not have yet, written for the laws the cyborg has, is stored and told to it once as an information event.
 */

/// world.time of the next look at the AI's guide.
/datum/ai_api_brain/cyborg/var/next_guide_check_time = 0

/// Takes the AI's current law guide if the cyborg has none like it, replacing a guide the cyborg wrote itself. Returns TRUE if it took one.
/datum/ai_api_brain/cyborg/proc/take_guide_from_ai()
	if(world.time < next_guide_check_time)
		return FALSE
	next_guide_check_time = world.time + AI_API_PLANNER_LINK_TICK_INTERVAL
	var/datum/ai_api_brain/ai/giver = get_duty_giver()
	var/datum/ai_api_law_guide/offered = giver?.law_guide
	if(!offered || offered.own || offered.law_hash != ai_api_planner_link_law_hash(pawn))
		return FALSE
	if(law_guide && !law_guide.own && law_guide.stored_time >= offered.stored_time)
		return FALSE
	store_law_guide(offered.text, offered.law_hash)
	var/datum/ai_api_event/news = queue_event(AI_API_EVENT_SYSTEM, replacetext(AI_API_PLANNER_LINK_GUIDE_EVENT, "%s", escape_untrusted_text(offered.text, AI_API_PLANNER_LINK_MAX_GUIDE_LENGTH)))
	if(news)
		news.info_only = TRUE
		news.priority = AI_API_PRIORITY_LOW
	return TRUE

/// A brain with nobody to write its law guide writes its own: how it acts under its laws.
/datum/ai_api_tool/set_law_guide
	name = "set_law_guide"
	description = "Write your own guide to your laws, only when you have no AI or planner: how you act under them. Kept in your context until your laws change."

/datum/ai_api_tool/set_law_guide/build_input_schema()
	return make_schema(list(
		"text" = text_property("Priority order, what each law means, 3-5 example scenarios.", AI_API_PLANNER_LINK_MAX_GUIDE_LENGTH),
	), list("text"))

/datum/ai_api_tool/set_law_guide/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/silicon/silicon_brain = brain
	if(!istype(silicon_brain) || !silicon_brain.pawn)
		return error("Only a cyborg or an AI can write a law guide.")
	if(!silicon_brain.must_write_own_guide())
		return error(AI_API_PLANNER_LINK_NOT_YOURS_TEXT)
	var/text = get_text_arg(input, "text", AI_API_PLANNER_LINK_MAX_GUIDE_LENGTH)
	if(!text)
		return error("Not stored: [describe_text_arg_problem(input, "text", AI_API_PLANNER_LINK_MAX_GUIDE_LENGTH)] Write how you act under your laws.")
	silicon_brain.store_law_guide(ai_api_strip_control_chars(text), ai_api_planner_link_law_hash(silicon_brain.pawn), TRUE)
	return success("Stored as your own guide. It stays in your context until your laws change or a guide from your AI replaces it.")

/// Asks the cyborg's AI how its laws apply. The planner of a Claude AI gets it as an event; any other AI hears it on Binary. Returns the tool result.
/datum/ai_api_tool/ask_ai/proc/ask_law_question(datum/ai_api_brain/cyborg/borg_brain, mob/living/silicon/robot/robot, question)
	var/mob/living/silicon/ai/ai = robot.connected_ai
	if(!ai || ai.stat == DEAD || istype(ai.loc, /obj/item/aicard) || borg_brain.must_write_own_guide())
		return error(AI_API_PLANNER_LINK_NO_AI_TEXT)
	var/datum/ai_api_brain/ai/ai_brain = ai.get_ai_api_brain()?.get_primary()
	if(ai_brain?.planner?.is_available())
		var/safe_name = ai_brain.escape_untrusted_text(robot.real_name, AI_API_SILICON_MAX_NAME_LENGTH)
		var/safe_question = ai_brain.escape_untrusted_text(question, AI_API_PLANNER_LINK_MAX_QUESTION_LENGTH)
		ai_brain.planner.queue_event(AI_API_EVENT_LAW_QUESTION, "<law_question from=\"[safe_name]\">[safe_question]</law_question> Answer with planner_to_cyborgs(to=\"[safe_name]\"); law_guide=true if it should become their guide.")
		return success("Your AI's planner was asked how your laws apply. Its answer arrives as an order from your AI: carry on with other work until then.")
	ai_api_binary_send(robot, "Law question: [question] How do my laws apply here?", ai_brain ? list(ai_brain) : list())
	return success("Your AI was asked on Binary how your laws apply. Its answer comes on Binary: carry on with other work until then.")
