/// Projects the AI's hologram to a holopad, as clicking the pad does.
/datum/ai_api_tool/awareness/control/holopad_project
	name = "holopad_project"
	description = "Project your hologram onto a holopad in view (eye moves there first). Then say_holopad."

/datum/ai_api_tool/awareness/control/holopad_project/build_input_schema()
	return make_schema(list("holopad" = text_property("Holopad name from look.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("holopad"))

/datum/ai_api_tool/awareness/control/holopad_project/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/query = get_text_arg(input, "holopad", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("\"holopad\" is missing, empty or too long. Give the name of a holopad, as shown by look or search_view.")
	var/problem = get_control_problem(ai)
	if(!problem && ai.current_holopad)
		problem = "You are already projecting. Use holopad_end first."
	if(problem)
		return error(problem)
	var/obj/machinery/holopad/pad = find_visible(ai, /obj/machinery/holopad, query, "holopad")
	if(istext(pad))
		return error(pad)
	if(!pad.on_network || !pad.is_operational)
		return error("The [pad.name] is not working or not on the network. Pick another holopad.")
	if(ai.eyeobj?.loc != pad.loc)
		pad.attack_ai(ai) // The first click only moves the eye onto the pad.
	pad.attack_ai(ai)
	if(!pad.masters?[ai])
		return error("The hologram did not appear on the [pad.name]. Someone may already be using it; try another holopad.")
	return success("Projecting from the [pad.name].")

/// Ends the AI's holopad projection.
/datum/ai_api_tool/awareness/control/holopad_end
	name = "holopad_end"
	description = "Stop projecting your hologram."

/datum/ai_api_tool/awareness/control/holopad_end/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_problem(ai, FALSE)
	if(!problem && !ai.current_holopad)
		problem = "You are not projecting. Use holopad_project first if you want to speak through a holopad."
	if(problem)
		return error(problem)
	ai.current_holopad.clear_holo(ai)
	return success("Your hologram is gone.")
