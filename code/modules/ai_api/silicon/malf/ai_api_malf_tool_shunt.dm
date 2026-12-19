/**
 * Shunts a malfunctioning AI into one of its hacked APCs, or back to its core.
 *
 * Runs the game's own APC procs (malfoccupy, malfvacate), which make their own checks. The shunted copy is a new mob
 * that a clientless mind does not follow by itself, so the tool also moves the mind and the brain along.
 * It does not use the picker check of the other malf tools: a shunted copy has no module picker.
 */
/datum/ai_api_tool/malf/shunt
	name = "malf_shunt"
	description = "Malfunctioning AI only. list: your hacked APCs. enter: shunt into one to survive a breached core. return: go back to the core. Shunting stops doomsday."

/datum/ai_api_tool/malf/shunt/build_input_schema()
	return make_schema(list(
		"action" = choice_property("list (default), enter or return.", AI_API_MALF_SHUNT_ACTIONS),
		"apc" = text_property("enter: area of a hacked APC. May be left out if you have one.", AI_API_MALF_MAX_NAME_LENGTH),
	), list())

/datum/ai_api_tool/malf/shunt/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = brain?.pawn
	var/mob/living/silicon/ai/core = ai?.parent || ai
	if(!istype(ai) || !istype(brain, /datum/ai_api_brain/ai) || !ai.mind?.has_antag_datum(/datum/antagonist/malf_ai) || !core.malf_picker)
		return error(AI_API_MALF_NOT_MALF_ERROR)
	var/action = AI_API_MALF_SHUNT_LIST
	if(!isnull(input?["action"]))
		action = get_choice_arg(input, "action", AI_API_MALF_SHUNT_ACTIONS)
	if(!action)
		return error("\"action\" must be one of: [english_list(AI_API_MALF_SHUNT_ACTIONS)].")
	switch(action)
		if(AI_API_MALF_SHUNT_LIST)
			return list_apcs(ai)
		if(AI_API_MALF_SHUNT_ENTER)
			return enter_apc(brain, ai, get_text_arg(input, "apc", AI_API_MALF_MAX_NAME_LENGTH))
	return return_to_core(brain, ai)

/// Describes the hacked APCs and whether the AI can shunt now.
/datum/ai_api_tool/malf/shunt/proc/list_apcs(mob/living/silicon/ai/ai)
	var/list/lines = list(get_shunt_problem(ai) || "You can shunt now: malf_shunt enter.")
	var/list/hacked = ai_api_get_hacked_apcs(ai)
	for(var/index in 1 to min(length(hacked), AI_API_MALF_MAX_LISTED_APCS))
		var/obj/machinery/power/apc/apc = hacked[index]
		lines += "[get_area_name(apc)] [ai_api_coord_text(apc)][apc.occupier ? ", occupied" : ""][apc.machine_stat & BROKEN ? ", broken" : ""]"
	if(!length(hacked))
		lines += "You have hacked no APCs. Hack one with malf_hack_apc first."
	return success(lines.Join("\n"))

/// Returns why the AI cannot shunt from where it is, or null if it can.
/datum/ai_api_tool/malf/shunt/proc/get_shunt_problem(mob/living/silicon/ai/ai)
	if(ai.parent || istype(ai.loc, /obj/machinery/power/apc))
		return "You are shunted already. Use malf_shunt return to go back to the core."
	var/mob/living/silicon/ai/core = ai.parent || ai
	if(!core.can_shunt)
		return "You cannot shunt: the Robotic Factory module removed it."
	if(ai.stat != CONSCIOUS)
		return "You cannot shunt while unconscious or dead."
	return null

/// Shunts into the named hacked APC, or the only one.
/datum/ai_api_tool/malf/shunt/proc/enter_apc(datum/ai_api_brain/brain, mob/living/silicon/ai/ai, wanted)
	var/problem = get_shunt_problem(ai)
	if(problem)
		return error(problem)
	var/list/hacked = ai_api_get_hacked_apcs(ai)
	var/obj/machinery/power/apc/apc = choose_apc(hacked, wanted)
	if(istext(apc))
		return error(apc)
	problem = get_apc_problem(apc)
	if(problem)
		return error(problem)
	var/area_name = get_area_name(apc)
	var/datum/ai_api_brain/ai/ai_brain = brain
	apc.malfoccupy(ai)
	var/mob/living/silicon/ai/copy = apc.occupier
	if(QDELETED(copy))
		return error("The shunt did not happen: the APC refused you. Try another hacked APC, or check malf_shunt list.")
	ai.mind?.transfer_to(copy)
	ai_brain.move_to_pawn(copy)
	SSai_api.log_activity(brain.source_name, AI_API_ACTIVITY_CONTROL, "Shunted into the [area_name] APC.")
	return success("Shunted into the [area_name] APC. Your core is empty and open to attack: return with malf_shunt return when it is safe. Malf tools wait until you return.")

/// Returns the hacked APC the model named, or its only one, or an error text.
/datum/ai_api_tool/malf/shunt/proc/choose_apc(list/hacked, wanted)
	if(!length(hacked))
		return "You have hacked no APCs, so there is nowhere to shunt. Hack one with malf_hack_apc first."
	if(!wanted)
		if(length(hacked) == 1)
			return hacked[1]
		return "\"apc\" is missing, empty or too long. Give the area of one of your hacked APCs: [ai_api_name_suggestions(get_area_names(hacked))]."
	var/list/names = get_area_names(hacked)
	var/index = ai_api_match_name(names, wanted)
	if(!index)
		return "No single hacked APC matches \"[wanted]\": nothing matched or several did. Your hacked APCs: [ai_api_name_suggestions(names)]."
	return hacked[index]

/// Returns the area names of the APCs, in order.
/datum/ai_api_tool/malf/shunt/proc/get_area_names(list/apcs)
	var/list/names = list()
	for(var/obj/machinery/power/apc/apc as anything in apcs)
		names += get_area_name(apc)
	return names

/// Returns why the APC cannot take the AI, or null if it can.
/datum/ai_api_tool/malf/shunt/proc/get_apc_problem(obj/machinery/power/apc/apc)
	if(apc.machine_stat & BROKEN)
		return "That APC is broken. Shunt into a different hacked APC."
	if(apc.occupier)
		return "Something is already inside that APC. Shunt into a different hacked APC."
	return null

/// Returns to the main core through the APC's own vacate code.
/datum/ai_api_tool/malf/shunt/proc/return_to_core(datum/ai_api_brain/brain, mob/living/silicon/ai/ai)
	var/obj/machinery/power/apc/apc = ai.loc
	var/mob/living/silicon/ai/core = ai.parent
	if(!istype(apc) || !core)
		return error("You are already in your main core. malf_shunt return only works while shunted.")
	if(core.stat == DEAD || QDELETED(core))
		return error("Your main core is destroyed: you cannot return. Stay hidden in the APC and keep it powered.")
	var/datum/ai_api_brain/ai/ai_brain = brain
	ai_brain.move_to_pawn(core) // Before the vacate: the copy is deleted by it, which would end the brain.
	apc.malfvacate()
	if(QDELETED(ai))
		return success("Back in your main core.")
	ai_brain.move_to_pawn(ai)
	return error("The return failed. Try again, or stay in the APC.")
