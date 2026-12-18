/// Changes the AI's hologram, with the same animal and unique choices and the crew records as the Change Hologram verb.
/datum/ai_api_tool/awareness/control/set_hologram_appearance
	name = "set_hologram_appearance"
	description = "Change the hologram you project from holopads. Pick an animal or unique look from the list, or a crew member as written in the error text (Name: Rank)."
	/// Every non-crew choice, as choice to list(icon file, icon state).
	var/static/list/looks

/datum/ai_api_tool/awareness/control/set_hologram_appearance/New()
	if(!looks)
		looks = get_looks()
	return ..()

/// Returns the animal and unique looks of the hologram verb as an assoc list of choice to list(icon file, icon state).
/datum/ai_api_tool/awareness/control/set_hologram_appearance/proc/get_looks()
	return list(
		"bear" = list('icons/mob/simple/animal.dmi', "bear"),
		"carp" = list('icons/mob/simple/animal.dmi', "carp"),
		"chicken" = list('icons/mob/simple/animal.dmi', "chicken_brown"),
		"corgi" = list('icons/mob/simple/pets.dmi', "corgi"),
		"cow" = list('icons/mob/simple/animal.dmi', "cow"),
		"crab" = list('icons/mob/simple/animal.dmi', "crab"),
		"fox" = list('icons/mob/simple/pets.dmi', "fox"),
		"goat" = list('icons/mob/simple/animal.dmi', "goat"),
		"cat" = list('icons/mob/simple/pets.dmi', "cat"),
		"cat2" = list('icons/mob/simple/pets.dmi', "cat2"),
		"poly" = list('icons/mob/simple/animal.dmi', "parrot_fly"),
		"pug" = list('icons/mob/simple/pets.dmi', "pug"),
		"spider" = list('icons/mob/simple/animal.dmi', "guard"),
		"default" = list('icons/mob/ai.dmi', "default"),
		"floating face" = list('icons/mob/ai.dmi', "floating face"),
		"xeno queen" = list('icons/mob/alien.dmi', "alienq"),
		"horror" = list('icons/mob/ai.dmi', "horror"),
	)

/datum/ai_api_tool/awareness/control/set_hologram_appearance/build_input_schema()
	if(!looks)
		looks = get_looks()
	return make_schema(list("choice" = text_property("One of: [english_list(assoc_to_keys(looks))]. Or a crew entry as written in the error text.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("choice"))

/// Returns the crew hologram choices as an assoc list of "Name: Rank" to the appearance of their record.
/datum/ai_api_tool/awareness/control/set_hologram_appearance/proc/get_crew_looks()
	var/list/crew = list()
	for(var/datum/record/locked/record in GLOB.manifest?.locked)
		crew["[record.name]: [record.rank]"] = record.character_appearance
	return crew

/datum/ai_api_tool/awareness/control/set_hologram_appearance/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	if(!looks)
		looks = get_looks()
	var/list/crew = get_crew_looks()
	var/choice = get_choice_arg(input, "choice", assoc_to_keys(looks) + assoc_to_keys(crew))
	if(!choice)
		return error("\"choice\" is missing or not a valid look. Use one of: [english_list(assoc_to_keys(looks))]. Crew entries, written Name: Rank: [length(crew) ? describe_candidates(assoc_to_keys(crew)) : "none on record"].")
	var/problem = get_problem(ai, FALSE)
	if(problem)
		return error(problem)
	var/icon/new_icon
	if(looks[choice])
		var/list/look = looks[choice]
		new_icon = getHologramIcon(icon(look[1], look[2]))
	else
		var/mutable_appearance/character_icon = crew[choice]
		if(!character_icon)
			return error("The record of \"[choice]\" has no appearance. Pick an animal or unique look instead.")
		character_icon.setDir(SOUTH)
		new_icon = getHologramIcon(icon(getFlatIcon(character_icon)))
	qdel(ai.holo_icon)
	ai.holo_icon = new_icon
	return success("Your hologram now looks like \"[choice]\".")

/// Changes the AI core's display, with the options of the Set AI Core Display verb.
/datum/ai_api_tool/awareness/control/set_core_display
	name = "set_core_display"
	description = "Change what your core's screen shows, from the same list as the Set AI Core Display verb."
	/// The displays the tool accepts: the verb's list without Portrait, which needs an uploaded image.
	var/list/displays

/datum/ai_api_tool/awareness/control/set_core_display/New()
	displays = GLOB.ai_core_display_screens - "Portrait"
	return ..()

/datum/ai_api_tool/awareness/control/set_core_display/build_input_schema()
	return make_schema(list("choice" = choice_property("The display.", displays)), list("choice"))

/datum/ai_api_tool/awareness/control/set_core_display/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/choice = get_choice_arg(input, "choice", displays)
	if(!choice)
		return error("\"choice\" is missing or not a valid display. Use one of: [english_list(displays)].")
	var/problem = get_problem(ai, FALSE)
	if(problem)
		return error(problem)
	ai.display_icon_override = choice
	ai.set_core_display_icon(choice)
	return success("Your core now shows \"[choice]\".")
