/// The planner's direct line to its cyborgs. The text reaches each cyborg as a trusted order from its AI. Nothing is said in game.
/datum/ai_api_tool/planner_to_cyborgs
	name = "planner_to_cyborgs"
	description = "Order or answer your cyborgs privately. law_guide=true also stores it as their law guide. Only synced cyborgs with your laws. Not heard in game."
	fire_and_forget = TRUE

/datum/ai_api_tool/planner_to_cyborgs/build_input_schema()
	return make_schema(list(
		"message" = text_property("An order or answer, or a full law guide with scenarios.", AI_API_PLANNER_LINK_MAX_GUIDE_LENGTH),
		"to" = text_property("Cyborg names, comma separated, or all. Defaults to all for a law guide.", AI_API_PLANNER_LINK_MAX_TARGET_LENGTH),
		"law_guide" = list("type" = "boolean", "description" = "Keep it as the law guide until replaced."),
	), list("message"))

/datum/ai_api_tool/planner_to_cyborgs/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/ai/planner/planner = brain
	if(!istype(planner) || !planner.front_desk || !isAI(planner.pawn))
		return error("Only the planner of an AI can message cyborgs.")
	var/as_guide = get_bool_arg(input, "law_guide", FALSE)
	if(isnull(as_guide))
		return error("Not sent: [describe_bool_arg_problem(input, "law_guide")]")
	var/max_length = as_guide ? AI_API_PLANNER_LINK_MAX_GUIDE_LENGTH : AI_API_PLANNER_LINK_MAX_MESSAGE_LENGTH
	var/message = get_text_arg(input, "message", max_length)
	if(!message)
		return error("Not sent: [describe_text_arg_problem(input, "message", max_length)] Say what the cyborgs should do.")
	if(as_guide && !length(planner.get_nameable_cyborgs()))
		planner.store_law_guide(message, ai_api_planner_link_law_hash(planner.pawn))
		return success("You have no cyborgs linked, so it is stored as the law guide for your front desk only, until you replace it.")
	var/list/named = resolve_targets(planner, input, as_guide)
	if(!islist(named))
		return error(named)
	return send_orders(planner, message, as_guide, named)

/// Returns the cyborgs the "to" argument names, or the text of the problem with it. "all" names every cyborg the AI can name.
/datum/ai_api_tool/planner_to_cyborgs/proc/resolve_targets(datum/ai_api_brain/ai/planner/planner, list/input, as_guide)
	var/to_text = get_text_arg(input, "to", AI_API_PLANNER_LINK_MAX_TARGET_LENGTH) || (as_guide ? AI_API_PLANNER_LINK_TARGET_ALL : null)
	var/list/by_name = list()
	for(var/mob/living/silicon/robot/cyborg as anything in planner.get_nameable_cyborgs())
		by_name[cyborg.real_name] = cyborg
	if(!to_text)
		return "Not sent: [describe_text_arg_problem(input, "to", AI_API_PLANNER_LINK_MAX_TARGET_LENGTH)] Name your cyborgs ([english_list(assoc_to_keys(by_name)) || "you have none"]) or give all."
	if(!length(by_name))
		return "Not sent: you have no cyborgs linked to you."
	if(LOWER_TEXT(to_text) == AI_API_PLANNER_LINK_TARGET_ALL)
		return by_name.Copy()
	var/list/named = list()
	var/list/targets = list()
	for(var/name in by_name)
		targets[name] = list()
	for(var/piece in splittext(to_text, ","))
		var/list/matches = ai_api_match_binary_targets(targets, piece)
		if(length(matches) != 1)
			return "Not sent: [length(matches) ? "[echo_text(piece)] fits several cyborgs" : "no cyborg of yours is called [echo_text(piece)]"]. Your cyborgs: [english_list(assoc_to_keys(by_name))]; or all."
		named[matches[1]] = by_name[matches[1]]
	return named

/// Sends the message to every cyborg in named that the AI may order, stores the guide when asked, and says who was refused and why.
/datum/ai_api_tool/planner_to_cyborgs/proc/send_orders(datum/ai_api_brain/ai/planner/planner, message, as_guide, list/named)
	var/mob/living/silicon/ai/ai_pawn = planner.pawn
	var/law_hash = ai_api_planner_link_law_hash(ai_pawn)
	var/list/reached = list()
	var/list/refused = list()
	for(var/name in named)
		var/mob/living/silicon/robot/cyborg = named[name]
		var/refusal = ai_api_planner_link_get_refusal(ai_pawn, cyborg)
		if(refusal)
			refused += "[planner.escape_untrusted_text(name, AI_API_SILICON_MAX_NAME_LENGTH)] ([refusal])"
			continue
		var/datum/ai_api_brain/cyborg/cyborg_brain = cyborg.ai_api_brain
		if(as_guide)
			cyborg_brain.store_law_guide(message, law_hash)
			cyborg_brain.receive_planner_order(AI_API_PLANNER_LINK_GUIDE_SENT_TEXT)
		else
			cyborg_brain.receive_planner_order(planner.escape_untrusted_text(message, AI_API_PLANNER_LINK_MAX_MESSAGE_LENGTH))
		reached += cyborg.real_name
	if(as_guide)
		planner.store_law_guide(message, law_hash)
	if(length(reached))
		planner.note_planner_told_cyborgs(message)
	return describe_outcome(reached, refused, as_guide)

/// Returns the result text: who was told and who was refused.
/datum/ai_api_tool/planner_to_cyborgs/proc/describe_outcome(list/reached, list/refused, as_guide)
	var/list/parts = list()
	parts += length(reached) ? "Told [english_list(reached)]." : "Nobody was told."
	if(length(refused))
		parts += "Refused: [english_list(refused)]. Only cyborgs linked to you with lawsync on and your laws can be ordered."
	if(as_guide)
		parts += "Stored as the law guide for your front desk[length(reached) ? " and those cyborgs" : ""] until you replace it."
	return success(parts.Join(" "))

/// Queues an urgent order from the cyborg's planner, which it trusts as its AI's, and ends any work it chose for itself.
/datum/ai_api_brain/cyborg/proc/receive_planner_order(escaped_message)
	queue_event_with_priority(AI_API_EVENT_PLANNER_ORDER, "<planner from=\"your AI\">[escaped_message]</planner>", AI_API_PRIORITY_URGENT)
	note_order()
