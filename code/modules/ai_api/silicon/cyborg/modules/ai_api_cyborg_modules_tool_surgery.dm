/// Body parts a surgery can target, the zones the surgery initiator accepts.
#define AI_API_SURGERY_ZONES list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_PRECISE_EYES, BODY_ZONE_PRECISE_MOUTH, BODY_ZONE_PRECISE_GROIN)
/// Body part used when a surgery tool is not told one.
#define AI_API_SURGERY_DEFAULT_ZONE BODY_ZONE_CHEST
/// Most surgeries listed at once.
#define AI_API_SURGERY_MAX_LISTED 40
/// Most tools named for one step of a surgery.
#define AI_API_SURGERY_MAX_TOOLS_PER_STEP 3

/**
 * Shared code of the surgery tools. The surgery initiator component (surgical drapes, bedsheets) asks for the
 * surgery with a TGUI list, which a clientless cyborg never answers, so these tools make the same choice by name.
 */
/datum/ai_api_tool/borg_action/surgery

/// Returns the surgery initiator component of the active item, or an error result that says how to get one.
/datum/ai_api_tool/borg_action/surgery/proc/get_initiator(mob/living/silicon/robot/borg)
	var/obj/item/active_item = borg.get_active_held_item()
	var/datum/component/surgery_initiator/initiator = active_item?.GetComponent(/datum/component/surgery_initiator)
	if(initiator)
		return initiator
	for(var/obj/item/candidate as anything in borg.model.modules)
		if(candidate.GetComponent(/datum/component/surgery_initiator))
			return error("Your active item cannot start a surgery. Equip [strip_html_simple(candidate.name, AI_API_BORG_MAX_QUERY_LENGTH)] with cyborg_select_tool first.")
	return error("None of your items can start a surgery. Surgical drapes do; only some models carry them, such as Medical.")

/// Returns the living creature the target argument names, as list(creature, label), or an error result.
/datum/ai_api_tool/borg_action/surgery/proc/resolve_patient(mob/living/silicon/robot/borg, list/input)
	var/list/resolved = resolve_named_target(borg, input, "target", "Say who to operate on. [describe_text_arg_problem(input, "target", AI_API_BORG_MAX_QUERY_LENGTH)] Use cyborg_look to see names.")
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	if(!isliving(resolved[1]))
		return error("[resolved[2]] is not a creature, so there is nothing to operate on. Choose a person or animal.")
	if(!borg.Adjacent(resolved[1]))
		return error("[resolved[2]] is too far away. Stand next to them with cyborg_move_to first.")
	return resolved

/// Returns the body part argument, the default if it is missing, or null if it is not a valid body part.
/datum/ai_api_tool/borg_action/surgery/proc/get_zone_arg(list/input)
	if(isnull(input?["body_part"]))
		return AI_API_SURGERY_DEFAULT_ZONE
	return get_choice_arg(input, "body_part", AI_API_SURGERY_ZONES)

/// Returns the sentence that rejects a bad body_part argument.
/datum/ai_api_tool/borg_action/surgery/proc/describe_zone_problem(list/input)
	return "body_part [echo_text(input?["body_part"])] is not a body part. Use one of: [english_list(AI_API_SURGERY_ZONES)]."

/// Makes the cyborg target the body part, as picking it on the zone selector does.
/datum/ai_api_tool/borg_action/surgery/proc/target_zone(mob/living/silicon/robot/borg, zone)
	var/atom/movable/screen/zone_sel/selector = borg.hud_used?.zone_select
	selector?.set_selected_zone(zone, borg)
	borg._set_zone_selected(zone)

/// Returns the surgeries the cyborg could start on the patient at the targeted body part, with the initiator's own checks.
/datum/ai_api_tool/borg_action/surgery/proc/find_available(datum/component/surgery_initiator/initiator, mob/living/silicon/robot/borg, mob/living/patient, zone)
	target_zone(borg, zone)
	return initiator.get_available_surgeries(borg, patient)

/// Returns why nothing can be operated on, as a sentence for the model.
/datum/ai_api_tool/borg_action/surgery/proc/describe_nothing_available(mob/living/patient, zone, label)
	if(patient.body_position != LYING_DOWN && (patient.mobility_flags & MOBILITY_LIEDOWN))
		return "Nothing to operate on: [label] is not lying down. Most surgeries need the patient lying down on a bed or table."
	return "No surgery is possible on [label]'s [parse_zone(zone)]. It may lack that body part, or no procedure fits it. Try another body_part."

/// Lists the surgeries available on a creature.
/datum/ai_api_tool/borg_action/surgery/list_available
	name = "cyborg_list_surgeries"
	description = "List the surgeries you could start on a creature next to you at a body part. Needs an item that starts surgery (surgical drapes) as your active item."

/datum/ai_api_tool/borg_action/surgery/list_available/build_input_schema()
	return make_schema(list(
		"target" = text_property("Name of the patient, as cyborg_look shows it.", AI_API_BORG_MAX_QUERY_LENGTH),
		"body_part" = choice_property("Body part to operate on. Default chest.", AI_API_SURGERY_ZONES),
	), list("target"))

/datum/ai_api_tool/borg_action/surgery/list_available/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/datum/component/surgery_initiator/initiator = get_initiator(borg)
	if(istype(initiator, /datum/ai_api_tool_result))
		return initiator
	var/list/patient_info = resolve_patient(borg, input)
	if(istype(patient_info, /datum/ai_api_tool_result))
		return patient_info
	var/zone = get_zone_arg(input)
	if(!zone)
		return error(describe_zone_problem(input))
	var/mob/living/patient = patient_info[1]
	var/list/available = find_available(initiator, borg, patient, zone)
	if(!length(available))
		return error(describe_nothing_available(patient, zone, patient_info[2]))
	var/list/names = list()
	for(var/datum/surgery/surgery as anything in available)
		if(length(names) >= AI_API_SURGERY_MAX_LISTED)
			break
		names += strip_html_simple(surgery.name, AI_API_BORG_MAX_QUERY_LENGTH)
	return success("Surgeries on [patient_info[2]]'s [parse_zone(zone)]: [english_list(names)]. Start one with cyborg_start_surgery.")

/// Starts a surgery the way choosing it in the initiator's list does.
/datum/ai_api_tool/borg_action/surgery/start
	name = "cyborg_start_surgery"
	description = "Start a surgery on a creature next to you: drape them for it. Names come from cyborg_list_surgeries. The result lists the tool each step needs; do the steps with cyborg_select_tool and cyborg_use_tool_on on the same patient, targeting the same body part."

/datum/ai_api_tool/borg_action/surgery/start/build_input_schema()
	return make_schema(list(
		"target" = text_property("Name of the patient, as cyborg_look shows it.", AI_API_BORG_MAX_QUERY_LENGTH),
		"surgery" = text_property("Name of the surgery, as cyborg_list_surgeries shows it.", AI_API_BORG_MAX_QUERY_LENGTH),
		"body_part" = choice_property("Body part to operate on. Default chest.", AI_API_SURGERY_ZONES),
	), list("target", "surgery"))

/datum/ai_api_tool/borg_action/surgery/start/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/datum/component/surgery_initiator/initiator = get_initiator(borg)
	if(istype(initiator, /datum/ai_api_tool_result))
		return initiator
	var/list/patient_info = resolve_patient(borg, input)
	if(istype(patient_info, /datum/ai_api_tool_result))
		return patient_info
	var/zone = get_zone_arg(input)
	if(!zone)
		return error(describe_zone_problem(input))
	var/mob/living/patient = patient_info[1]
	var/list/available = find_available(initiator, borg, patient, zone)
	if(!length(available))
		return error(describe_nothing_available(patient, zone, patient_info[2]))
	var/datum/surgery/chosen = pick_surgery(input, available)
	if(istype(chosen, /datum/ai_api_tool_result))
		return chosen
	return begin_surgery(initiator, borg, patient, patient_info[2], zone, chosen)

/// Returns the available surgery the surgery argument names, or an error result.
/datum/ai_api_tool/borg_action/surgery/start/proc/pick_surgery(list/input, list/available)
	var/query = get_text_arg(input, "surgery", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "surgery", AI_API_BORG_MAX_QUERY_LENGTH)] Use cyborg_list_surgeries to see the names.")
	var/list/by_name = list()
	for(var/datum/surgery/surgery as anything in available)
		by_name[strip_html_simple(surgery.name, AI_API_BORG_MAX_QUERY_LENGTH)] = surgery
	var/list/matches = find_matches(assoc_to_keys(by_name), query)
	if(!length(matches))
		return error("No available surgery is called [echo_text(query)]. Available: [describe_candidates(assoc_to_keys(by_name))].")
	if(length(matches) > 1)
		return error("[echo_text(query)] matches several surgeries: [describe_candidates(matches)]. Use the full name.")
	return by_name[matches[1]]

/// Starts the surgery with the initiator's own procedure, then reports the steps. Returns a tool result.
/datum/ai_api_tool/borg_action/surgery/start/proc/begin_surgery(datum/component/surgery_initiator/initiator, mob/living/silicon/robot/borg, mob/living/patient, label, zone, datum/surgery/chosen)
	for(var/datum/surgery/ongoing as anything in patient.surgeries)
		if(ongoing.location == zone)
			return error("A surgery is already under way on [label]'s [parse_zone(zone)]. Continue it with cyborg_use_tool_on, or use your drapes again to close it up.")
	// The initiator reads the user from here when it checks that clothes are out of the way.
	initiator.last_user_ref = WEAKREF(borg)
	if(initiator.surgery_needs_exposure(chosen, patient))
		return error("[label]'s [parse_zone(zone)] is covered. Take off or open the clothing there first, then try again.")
	initiator.try_choose_surgery(borg, patient, chosen)
	for(var/datum/surgery/started as anything in patient.surgeries)
		if(started.location == zone && started.type == chosen.type)
			return success("Started [strip_html_simple(started.name, AI_API_BORG_MAX_QUERY_LENGTH)] on [label]'s [parse_zone(zone)]. Steps, each done with cyborg_use_tool_on on [label]: [describe_steps(started)].")
	return error("The surgery could not be started: [label] must stay next to you, and you must keep your drapes in hand.")

/// Returns the steps of the surgery with the tool each needs, as one line.
/datum/ai_api_tool/borg_action/surgery/start/proc/describe_steps(datum/surgery/surgery)
	var/list/lines = list()
	var/step_number = 0
	for(var/step_type in surgery.steps)
		step_number++
		var/datum/surgery_step/step = GLOB.surgery_steps[step_type]
		if(!step)
			continue
		lines += "[step_number]. [strip_html_simple(step.name, AI_API_BORG_MAX_QUERY_LENGTH)] ([describe_implements(step)])"
	return jointext(lines, "; ")

/// Returns the tools a surgery step accepts as short text.
/datum/ai_api_tool/borg_action/surgery/start/proc/describe_implements(datum/surgery_step/step)
	if(step.accept_hand)
		return "no tool, empty hand"
	if(step.accept_any_item)
		return "any item"
	var/list/tools = list()
	for(var/implement in step.implements)
		if(length(tools) >= AI_API_SURGERY_MAX_TOOLS_PER_STEP)
			break
		if(ispath(implement, /obj/item))
			var/obj/item/implement_item = implement
			tools += strip_html_simple(initial(implement_item.name), AI_API_BORG_MAX_QUERY_LENGTH)
		else if(istext(implement))
			tools += strip_html_simple(implement, AI_API_BORG_MAX_QUERY_LENGTH)
	return length(tools) ? english_list(tools, and_text = " or ") : "see the step name"

#undef AI_API_SURGERY_ZONES
#undef AI_API_SURGERY_DEFAULT_ZONE
#undef AI_API_SURGERY_MAX_LISTED
#undef AI_API_SURGERY_MAX_TOOLS_PER_STEP
