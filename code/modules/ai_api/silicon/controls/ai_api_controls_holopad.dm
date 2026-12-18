/// Projects the AI's hologram to a holopad, as clicking the pad does.
/datum/ai_api_tool/awareness/control/holopad_project
	name = "holopad_project"
	description = "Project your hologram onto a holopad your eye can see, as clicking it does. Your eye moves to the pad first if it is elsewhere. Then say_holopad speaks through it. Use holopad_end to stop."

/datum/ai_api_tool/awareness/control/holopad_project/build_input_schema()
	return make_schema(list("holopad" = text_property("Name of the holopad, as shown by look.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("holopad"))

/datum/ai_api_tool/awareness/control/holopad_project/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/query = get_text_arg(input, "holopad", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("\"holopad\" is missing, empty or too long. Give the name of a holopad in view, as shown by look; move your eye with camera_goto if none is near.")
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
	description = "Stop projecting your hologram from the holopad you are using."

/datum/ai_api_tool/awareness/control/holopad_end/execute(datum/ai_api_brain/brain, list/input)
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
