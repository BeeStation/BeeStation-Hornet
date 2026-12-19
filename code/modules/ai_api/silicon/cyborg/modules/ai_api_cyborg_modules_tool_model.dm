/// Picks the cyborg's model by name, which a fresh cyborg does with a radial menu that a clientless cyborg cannot answer.
/datum/ai_api_tool/borg_action/choose_model
	name = "cyborg_choose_model"
	description = "Choose your model (module and tool set). A Default cyborg should choose now (Engineering, Medical...). Permanent. Wrong name lists valid ones."

/datum/ai_api_tool/borg_action/choose_model/build_input_schema()
	return make_schema(list("model" = text_property("Model name, e.g. Engineering.", AI_API_BORG_MAX_QUERY_LENGTH)), list("model"))

/datum/ai_api_tool/borg_action/choose_model/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/problem = ai_api_cyborg_get_model_change_problem(borg)
	if(problem)
		return error(problem)
	var/query = get_text_arg(input, "model", AI_API_BORG_MAX_QUERY_LENGTH)
	var/list/choices = borg.get_selectable_models()
	if(!query)
		return error("[describe_text_arg_problem(input, "model", AI_API_BORG_MAX_QUERY_LENGTH)] Pass one of: [english_list(assoc_to_keys(choices))].")
	var/list/matches = find_matches(assoc_to_keys(choices), query)
	if(!length(matches))
		return error("There is no model called [echo_text(query)]. Choose one of: [english_list(assoc_to_keys(choices))].")
	if(length(matches) > 1)
		return error("[echo_text(query)] matches several models: [describe_candidates(matches)]. Use the full name.")
	var/chosen_name = matches[1]
	// The same proc the radial's result leads to. It fails if the model refuses the change.
	if(!borg.model.transform_to(choices[chosen_name]))
		return error("The change to [chosen_name] was refused. Wait a few seconds and try again.")
	return success("You are now a [chosen_name] model. The change takes a few seconds, during which you cannot move. Use cyborg_select_tool to see and equip your new items.")

/// Returns why the cyborg cannot pick a model now, as a sentence for the model, or null if it can.
/proc/ai_api_cyborg_get_model_change_problem(mob/living/silicon/robot/borg)
	if(borg.model.type != /obj/item/robot_model)
		return "You already have the [strip_html_simple(borg.model.name, AI_API_BORG_MAX_QUERY_LENGTH)] model. The model is chosen only once, by a new cyborg."
	if(borg.wires.is_cut(WIRE_RESET_MODEL))
		return "The model installer does not reply: its wire is cut. Someone must mend the cyborg's wires."
	if(HAS_TRAIT(borg, TRAIT_NO_TRANSFORM))
		return "You are still changing shape. Wait a few seconds."
	return null

/// Makes a Default cyborg take the model the station needs: the first of the priority list that no other cyborg has. Returns its name, or null if it could not change.
/proc/ai_api_cyborg_pick_needed_model(mob/living/silicon/robot/borg)
	if(QDELETED(borg) || !borg.model || ai_api_cyborg_get_model_change_problem(borg))
		return null
	var/list/choices = borg.get_selectable_models()
	var/chosen_name
	for(var/model_name in AI_API_CYBORG_MODEL_PRIORITY)
		if(!choices[model_name])
			continue
		chosen_name ||= model_name // The first offered one is the fallback when every model is taken.
		if(!ai_api_cyborg_model_is_taken(borg, choices[model_name]))
			chosen_name = model_name
			break
	if(!chosen_name || !borg.model.transform_to(choices[chosen_name]))
		return null
	return chosen_name

/// Returns TRUE if a cyborg other than this one has the model type.
/proc/ai_api_cyborg_model_is_taken(mob/living/silicon/robot/borg, model_type)
	for(var/mob/living/silicon/robot/other as anything in GLOB.cyborg_list)
		if(other != borg && other.model?.type == model_type)
			return TRUE
	return FALSE
