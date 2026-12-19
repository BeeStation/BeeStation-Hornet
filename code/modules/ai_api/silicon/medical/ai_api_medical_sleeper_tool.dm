/**
 * Reads a sleeper in view and works it: injects a vial into the occupant, opens or closes the door, ejects a vial,
 * or (a cyborg only) loads the person it pulls.
 *
 * Every change is the sleeper's own ui_act, run through the interface bridge, so its checks apply: power, access,
 * the limit on how much of a chemical the occupant may already hold, and the random choice of a scrambled sleeper.
 * Used by both the AI and a cyborg.
 */
/datum/ai_api_tool/awareness/control/sleeper
	name = "sleeper"
	description = "Read a sleeper in view (name, #handle or \"x,y\"): occupant, vials, door. Actions: inject a vial into the occupant, door, eject a vial, load (cyborg) the person you pull."
	viewer_type = /mob/living/silicon
	missing_body_text = "You have no silicon body."
	/// The actions the tool accepts.
	var/static/list/actions = list(AI_API_SLEEPER_INJECT, AI_API_SLEEPER_DOOR, AI_API_SLEEPER_EJECT, AI_API_SLEEPER_LOAD)

/datum/ai_api_tool/awareness/control/sleeper/build_input_schema()
	return make_schema(list(
		"sleeper" = text_property("Sleeper name from look, \"x,y\" or #handle.", AI_API_SLEEPER_MAX_QUERY_LENGTH),
		"action" = choice_property("Omit to just read it. door opens or closes it; load needs the person you pull beside it.", actions),
		"chem" = text_property("For inject and eject: the vial number from the read, or a chemical name.", AI_API_SLEEPER_MAX_QUERY_LENGTH),
	), list("sleeper"))

/datum/ai_api_tool/awareness/control/sleeper/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/action = get_choice_arg(input, "action", actions)
	if(!isnull(input["action"]) && !action)
		return error("\"action\" is not valid. Use one of: [english_list(actions)], or leave it out to just read the sleeper.")
	var/obj/machinery/sleeper/inside = get_sleeper_inside(viewer)
	if(inside)
		return act_from_inside(viewer, inside, action, input)
	var/query = get_text_arg(input, "sleeper", AI_API_SLEEPER_MAX_QUERY_LENGTH)
	if(!query)
		return error("\"sleeper\" is missing, empty or too long. Give the name of a sleeper in view (look or search_view), its #handle (with or without the #) or its coordinates as \"x,y\".")
	var/problem = action ? get_control_problem(viewer) : get_problem(viewer)
	if(problem)
		return error(problem)
	var/obj/machinery/sleeper/sleeper = find_sleeper(viewer, query)
	if(istext(sleeper))
		return error(sleeper)
	if(!action)
		return success(describe_sleeper(viewer, sleeper))
	problem = apply_action(viewer, sleeper, action, input)
	if(problem)
		return error(problem)
	return success("Done.\n[describe_sleeper(viewer, sleeper)]")

/// Does the action on the sleeper. Returns an error text, or null if it was done.
/datum/ai_api_tool/awareness/control/sleeper/proc/apply_action(mob/living/silicon/viewer, obj/machinery/sleeper/sleeper, action, list/input)
	if(action == AI_API_SLEEPER_LOAD)
		return load_occupant(viewer, sleeper)
	if(action == AI_API_SLEEPER_DOOR)
		return toggle_door(viewer, sleeper)
	if(!sleeper.is_operational)
		return "The [sleeper.name] is not operational (unpowered or broken), so it cannot inject or eject. Restore power to its area or repair it."
	var/index = resolve_vial(sleeper, input["chem"])
	if(istext(index))
		return index
	if(action == AI_API_SLEEPER_EJECT)
		return run_sleeper_action(viewer, sleeper, AI_API_SLEEPER_UI_EJECT, index)
	return inject_vial(viewer, sleeper, index)

/// Injects vial number index. Returns an error text, or null if the occupant received something.
/datum/ai_api_tool/awareness/control/sleeper/proc/inject_vial(mob/living/silicon/viewer, obj/machinery/sleeper/sleeper, index)
	var/mob/living/patient = sleeper.occupant
	if(!isliving(patient))
		return "Nobody is inside the [sleeper.name], so there is nobody to inject. Check the door state: load someone in and close it first."
	if(!sleeper.chem_allowed(index))
		return "The sleeper blocks vial [index] for now: the occupant already holds as much of that chemical as it allows. Wait for it to wear off, or pick another vial."
	var/before = describe_reagents(patient.reagents)
	log_game("[key_name(viewer)] (AI API) injected vial [index] of [sleeper.name] into [key_name(patient)].")
	var/problem = run_sleeper_action(viewer, sleeper, AI_API_SLEEPER_UI_INJECT, index)
	if(problem)
		return problem
	if(describe_reagents(patient.reagents) == before)
		return "The injection changed nothing: the vial may be empty. Read the sleeper to see what its vials hold."
	return null

/// Opens or closes the door through the sleeper's own door action. Returns an error text, or null if the door changed.
/datum/ai_api_tool/awareness/control/sleeper/proc/toggle_door(mob/living/silicon/viewer, obj/machinery/sleeper/sleeper)
	var/was_open = sleeper.state_open
	if(was_open && get_turf(viewer) == get_turf(sleeper))
		return "You are standing on the [sleeper.name]'s tile: closing its door would shut you inside it. Step off first (cyborg_move_to a tile beside it), then close it from there."
	var/problem = run_sleeper_action(viewer, sleeper, AI_API_SLEEPER_UI_DOOR)
	if(problem)
		return problem
	if(sleeper.state_open == was_open)
		return "The door did not move. A sleeper with its maintenance panel open will not close; close the panel first."
	return null

/// Runs one of the sleeper's own interface actions, with the vial number if there is one. Returns an error text, or null.
/datum/ai_api_tool/awareness/control/sleeper/proc/run_sleeper_action(mob/living/silicon/viewer, obj/machinery/sleeper/sleeper, ui_action, index)
	var/list/params = isnull(index) ? list() : list(AI_API_SLEEPER_UI_CHEM = index)
	var/list/outcome = GLOB.ai_api_ui_bridge.run_action(viewer, sleeper, ui_action, params)
	if(outcome["refused"])
		return outcome["refused"]
	return null

/// Returns the number of the vial the model named, or an error text. The name matches a vial's chemicals or label.
/datum/ai_api_tool/awareness/control/sleeper/proc/resolve_vial(obj/machinery/sleeper/sleeper, chem)
	if(!length(sleeper.inserted_vials))
		return "The [sleeper.name] has no vials inserted, so it holds nothing to inject or eject."
	var/number = isnum(chem) ? chem : (istext(chem) && length(chem) <= AI_API_SLEEPER_MAX_QUERY_LENGTH ? text2num(chem) : null)
	if(!isnull(number))
		if(number < 1 || number > length(sleeper.inserted_vials) || round(number) != number)
			return "There is no vial [number]: the sleeper has vials 1 to [length(sleeper.inserted_vials)]."
		return number
	var/query = get_text_arg(list("chem" = chem), "chem", AI_API_SLEEPER_MAX_QUERY_LENGTH)
	if(!query)
		return "\"chem\" is missing. Give the vial number (1 to [length(sleeper.inserted_vials)]) or a chemical name from the sleeper's read."
	var/list/matches = list()
	for(var/index in 1 to length(sleeper.inserted_vials))
		if(vial_matches(sleeper.inserted_vials[index], query))
			matches += index
	if(!length(matches))
		return "No vial holds \"[strip_html_simple(query, AI_API_SLEEPER_MAX_QUERY_LENGTH)]\". Read the sleeper for the vials and their numbers."
	if(length(matches) > 1)
		return "\"[strip_html_simple(query, AI_API_SLEEPER_MAX_QUERY_LENGTH)]\" is in several vials ([english_list(matches)]). Give the vial number."
	return matches[1]

/// Returns TRUE if the vial holds a reagent whose name contains the text, or is labelled with it.
/datum/ai_api_tool/awareness/control/sleeper/proc/vial_matches(obj/item/reagent_containers/vial, query)
	for(var/datum/reagent/chemical as anything in vial.reagents?.reagent_list)
		if(findtext(chemical.name, query))
			return TRUE
	return !!findtext(vial.label_name, query)

/// Puts the person the cyborg pulls into the open sleeper, as the game's drag and drop does. Returns an error text, or null if done.
/datum/ai_api_tool/awareness/control/sleeper/proc/load_occupant(mob/living/silicon/viewer, obj/machinery/sleeper/sleeper)
	if(!iscyborg(viewer))
		return "Only a cyborg can load someone: you have no hands. Direct a cyborg to drag them next to the sleeper (cyborg_drag_to), or just close the door once they are on its tile."
	var/mob/living/carbon/victim = viewer.pulling
	if(!iscarbon(victim))
		return "You are not pulling a person. Pull them first (cyborg_pull, or stun and drag them), stand next to the sleeper, then load."
	if(!state_open_for_loading(sleeper))
		return "The [sleeper.name] cannot take anyone now: it must be open, empty and have its maintenance panel shut. Use action door to open it."
	if(!sleeper.Adjacent(viewer) || !sleeper.Adjacent(victim))
		return "You and the person you pull must be right next to the [sleeper.name]. Walk to it with the person (cyborg_move_to) and try again."
	log_game("[key_name(viewer)] (AI API) loaded [key_name(victim)] into [sleeper.name].")
	sleeper.close_machine(victim)
	if(sleeper.occupant != victim)
		return "[victim.name] did not go in: they may be restrained to something or have someone on them. Free them and try again."
	return null

/// Returns TRUE if the sleeper is open, empty and not being serviced.
/datum/ai_api_tool/awareness/control/sleeper/proc/state_open_for_loading(obj/machinery/sleeper/sleeper)
	return sleeper.state_open && !sleeper.occupant && !sleeper.panel_open
