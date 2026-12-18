/**
 * Reads a sleeper for the model: its door, its occupant and what each of its vials holds.
 *
 * Only reads. The sleeper tool's own file changes things, always through the sleeper's ui_act.
 */
/datum/ai_api_tool/awareness/control/sleeper

/// Returns the sleeper's door, occupant and vials as text.
/datum/ai_api_tool/awareness/control/sleeper/proc/describe_sleeper(mob/living/silicon/viewer, obj/machinery/sleeper/sleeper)
	var/datum/ai_api_handle_table/handles = ai_api_handle_table_of(viewer)
	var/list/lines = list("[sleeper.name] [ai_api_handle_tag(handles, sleeper)] [ai_api_coord_text(sleeper)]: door [sleeper.state_open ? "OPEN" : "CLOSED"][describe_machine_state(sleeper)].")
	lines += describe_occupant(handles, sleeper)
	lines += describe_vials(sleeper)
	return lines.Join("\n")

/// Returns ", unpowered", ", emagged: it injects at random" and the like, or an empty text.
/datum/ai_api_tool/awareness/control/sleeper/proc/describe_machine_state(obj/machinery/sleeper/sleeper)
	var/text = ""
	if(!sleeper.is_operational)
		text += ", NOT OPERATIONAL (unpowered or broken)"
	if(sleeper.panel_open)
		text += ", maintenance panel open"
	if(sleeper.obj_flags & EMAGGED)
		text += ", scrambled: it injects a RANDOM vial"
	return text

/// Returns the occupant line, with the reagents already in them, or a line saying nobody is inside.
/datum/ai_api_tool/awareness/control/sleeper/proc/describe_occupant(datum/ai_api_handle_table/handles, obj/machinery/sleeper/sleeper)
	var/mob/living/patient = sleeper.occupant
	if(!isliving(patient))
		return "Nobody is inside."
	var/percent = patient.maxHealth ? round(patient.health / patient.maxHealth * 100) : 0
	var/state = patient.stat == DEAD ? "DEAD" : (patient.stat == CONSCIOUS ? "awake" : "asleep")
	var/damage = describe_damage(patient)
	return "Inside: [strip_html_simple(patient.name, AI_API_SLEEPER_MAX_QUERY_LENGTH)] [ai_api_handle_tag(handles, patient)], health [percent]%, [state][length(damage) ? ", hurt by [damage]" : ""]. In their blood: [describe_reagents(patient.reagents)]."

/// Returns the damage types of the mob that are worth naming, as "brute 40, burn 12", or an empty text.
/datum/ai_api_tool/awareness/control/sleeper/proc/describe_damage(mob/living/patient)
	var/list/shown = list()
	var/list/losses = list("brute" = patient.getBruteLoss(), "burn" = patient.getFireLoss(), "toxin" = patient.getToxLoss(), "oxygen" = patient.getOxyLoss(), "clone" = patient.getCloneLoss(), "brain" = patient.getOrganLoss(ORGAN_SLOT_BRAIN))
	for(var/kind in losses)
		if(losses[kind] >= AI_API_SLEEPER_DAMAGE_SHOWN)
			shown += "[kind] [round(losses[kind])]"
	return shown.Join(", ")

/// Returns a reagent holder's contents as "morphine 8u, epinephrine 3u", or "nothing".
/datum/ai_api_tool/awareness/control/sleeper/proc/describe_reagents(datum/reagents/holder)
	if(!length(holder?.reagent_list))
		return "nothing"
	var/list/parts = list()
	for(var/datum/reagent/chemical as anything in holder.reagent_list)
		if(length(parts) >= AI_API_SLEEPER_MAX_REAGENTS)
			parts += "more"
			break
		parts += "[chemical.name] [round(chemical.volume, 0.1)]u"
	return parts.Join(", ")

/// Returns the vial lines: number, contents and whether an injection is allowed now.
/datum/ai_api_tool/awareness/control/sleeper/proc/describe_vials(obj/machinery/sleeper/sleeper)
	if(!length(sleeper.inserted_vials))
		return "No vials are inserted."
	var/list/lines = list("Vials (number: contents):")
	for(var/index in 1 to length(sleeper.inserted_vials))
		var/obj/item/reagent_containers/vial = sleeper.inserted_vials[index]
		lines += "[index]: [describe_reagents(vial.reagents)] - [describe_allowed(sleeper, index)]"
	return lines.Join("\n")

/// Returns whether the sleeper would inject the vial now, in words.
/datum/ai_api_tool/awareness/control/sleeper/proc/describe_allowed(obj/machinery/sleeper/sleeper, index)
	if(!isliving(sleeper.occupant))
		return "needs an occupant"
	return sleeper.chem_allowed(index) ? "can inject" : "BLOCKED: the occupant already has too much of it"
