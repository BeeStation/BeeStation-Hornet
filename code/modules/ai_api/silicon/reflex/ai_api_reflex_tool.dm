/**
 * Lets the AI or a cyborg list its reflexes and turn them on or off, or change what they do.
 * The reflexes are in ai_api_reflex_ai.dm and ai_api_reflex_cyborg.dm.
 */
/datum/ai_api_tool/reflexes
	name = "reflexes"
	description = "list or set your instant reflexes: turn one off or change its response when your laws or plan expect it to fire. Skill silicon_reflexes says which."

/datum/ai_api_tool/reflexes/build_input_schema()
	return make_schema(list(
		"action" = choice_property("list your reflexes, or set one.", AI_API_REFLEX_ACTIONS),
		"name" = text_property("set: reflex name from list.", AI_API_REFLEX_MAX_NAME_LENGTH),
		"on" = list("type" = "boolean", "description" = "set: turn the reflex on or off."),
		"response" = choice_property("set: what it does. Options differ per reflex, see list.", AI_API_REFLEX_RESPONSES),
		"threshold" = number_property("set core_low_shunt: core health % to shunt under.", 1, 99),
		"apc" = text_property("set core_low_shunt: area of the hacked APC to shunt into.", AI_API_REFLEX_MAX_NAME_LENGTH),
	), list("action"))

/datum/ai_api_tool/reflexes/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/silicon/silicon_brain = brain
	if(!istype(silicon_brain) || !silicon_brain.pawn)
		return error("You have no body, so you have no reflexes.")
	var/datum/ai_api_reflex_set/reflexes = silicon_brain.get_reflexes()
	reflexes.sync_pawn()
	switch(get_choice_arg(input, "action", AI_API_REFLEX_ACTIONS))
		if("list")
			return list_reflexes(reflexes)
		if("set")
			return set_reflex(reflexes, input)
	return error("action must be list or set, not [echo_text(input?["action"])].")

/// Returns every reflex with its settings.
/datum/ai_api_tool/reflexes/proc/list_reflexes(datum/ai_api_reflex_set/reflexes)
	var/list/lines = list()
	for(var/reflex_name in reflexes.reflexes)
		var/datum/ai_api_reflex/reflex = reflexes.reflexes[reflex_name]
		lines += reflex.get_list_line()
	return success(lines.Join("\n"))

/// Changes one reflex as the input says.
/datum/ai_api_tool/reflexes/proc/set_reflex(datum/ai_api_reflex_set/reflexes, list/input)
	var/reflex_name = get_text_arg(input, "name", AI_API_REFLEX_MAX_NAME_LENGTH)
	var/datum/ai_api_reflex/reflex = reflex_name ? reflexes.find(reflex_name) : null
	if(!reflex)
		return error("name is missing or not one of your reflexes. Your reflexes: [english_list(assoc_to_keys(reflexes.reflexes))]. Use reflexes list for what each does.")
	var/enabled = get_bool_arg(input, "on", reflex.enabled)
	if(isnull(enabled))
		return error("on must be true or false, not [echo_text(input["on"])].")
	var/response = reflex.response
	if(!isnull(input["response"]))
		response = get_choice_arg(input, "response", reflex.response_options)
		if(!response)
			return error("response for [reflex.name] must be one of: [english_list(reflex.response_options)], not [echo_text(input["response"])].")
	var/problem = apply_extras(reflex, input, enabled)
	if(problem)
		return error(problem)
	reflex.enabled = enabled
	reflex.response = response
	return success("[reflex.name] is now [enabled ? "on" : "off"], response [response]. [reflexes.get_state_line() || "All your reflexes are as at the start."]")

/// Sets the threshold and preferred APC, and checks that a shunt reflex can work. Returns an error text, or null if all is well.
/datum/ai_api_tool/reflexes/proc/apply_extras(datum/ai_api_reflex/reflex, list/input, enabled)
	if(!isnull(input["threshold"]) || !isnull(input["apc"]))
		if(!reflex.uses_threshold)
			return "threshold and apc only apply to core_low_shunt."
	if(!isnull(input["threshold"]))
		var/threshold = get_number_arg(input, "threshold", 1, 99)
		if(isnull(threshold))
			return "threshold must be a number from 1 to 99: the core health percentage to shunt under."
		reflex.threshold = round(threshold)
	if(!istype(reflex, /datum/ai_api_reflex/ai/core_low_shunt))
		return null
	var/datum/ai_api_reflex/ai/core_low_shunt/shunt_reflex = reflex
	if(!isnull(input["apc"]))
		shunt_reflex.preferred_apc = get_text_arg(input, "apc", AI_API_REFLEX_MAX_NAME_LENGTH)
	var/mob/living/silicon/ai/ai_pawn = shunt_reflex.get_ai()
	return enabled && ai_pawn ? shunt_reflex.get_problem(ai_pawn) : null
