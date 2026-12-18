/**
 * Clicks a machine the silicon can see, as its own click would, for machines that have no tgui interface:
 * emitters, digital valves, wall buttons (radiation shutters, the supermatter ejection button), fire alarms, firelocks.
 *
 * The tool calls the procs the silicon's click handler calls, after the checks the click handler makes, and says what
 * visibly changed. Chat the machine sends (the game's own "The controls are locked!") is added by the brain.
 * Not offered to the model itself, only its subtypes are.
 */
/datum/ai_api_tool/awareness/control/machine_click
	/// The tool that opens interfaces, which the model is sent to when a machine has one.
	var/interface_tool = "open_interface"
	/// What the click is called in results, "click" for a plain one.
	var/static/list/click_names = list(
		AI_API_CLICK_PLAIN = "clicked",
		AI_API_CLICK_SHIFT = "shift-clicked",
		AI_API_CLICK_CTRL = "control-clicked",
		AI_API_CLICK_ALT = "alt-clicked",
		AI_API_CLICK_CTRL_SHIFT = "control-shift-clicked",
	)

/datum/ai_api_tool/awareness/control/machine_click/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/click = read_click(input)
	if(!click)
		return error("\"click\" is missing or not valid. Use one of: [english_list(assoc_to_keys(click_names))].")
	var/query = get_text_arg(input, "target", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("\"target\" is missing, empty or too long. Give the name of a machine in view, as shown by look or search_view.")
	var/problem = get_control_problem(viewer)
	if(problem)
		return error(problem)
	var/obj/machinery/target = find_visible(viewer, /obj/machinery, query, "machine")
	if(istext(target))
		return error(target)
	return click_machine(brain, viewer, target, click)

/// Returns the click kind the input asks for, or null if it is missing or not one of the kinds. Subtypes with one kind override.
/datum/ai_api_tool/awareness/control/machine_click/proc/read_click(list/input)
	return get_choice_arg(input, "click", assoc_to_keys(click_names))

/// Does the click on a machine that was found, and returns the tool result. Takes no names, so it can be called with any machine.
/datum/ai_api_tool/awareness/control/machine_click/proc/click_machine(datum/ai_api_brain/brain, mob/living/silicon/user, obj/machinery/target, click)
	var/problem = get_click_problem(user, target, click)
	if(problem)
		return error(problem)
	var/datum/ai_api_click_snapshot/before = new(target)
	usr = user
	press(user, target, click)
	return describe_outcome(brain, target, before, click)

/// Returns why the click cannot be made at all, or null. Mirrors the checks of the click handler.
/datum/ai_api_tool/awareness/control/machine_click/proc/get_click_problem(mob/living/silicon/user, obj/machinery/target, click)
	if(QDELETED(target))
		return "That machine no longer exists. Call look to see what is there now."
	var/shown_name = strip_html_simple(target.name, AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!user.can_interact_with(target))
		return "You cannot reach the [shown_name]: it is out of reach of your control, jammed, or out of your view. Look again or move closer."
	if(click == AI_API_CLICK_PLAIN && has_interface(target))
		return "The [shown_name] opens an interface when clicked, not a switch. Use [interface_tool] with its name to read it, then its interface action tool to use it."
	return null

/// Returns TRUE if the interface registry knows a tgui interface for the machine.
/datum/ai_api_tool/awareness/control/machine_click/proc/has_interface(obj/machinery/target)
	var/datum/ai_api_ui_info/info = GLOB.ai_api_ui_registry.get_info(target)
	return !info.restricted && !!info.interface

/// Makes the click with the procs of the silicon's own click handler. Subtypes override.
/datum/ai_api_tool/awareness/control/machine_click/proc/press(mob/living/silicon/user, obj/machinery/target, click)
	return

/// Returns the result for a click that was made: what changed, or why nothing seems to have.
/datum/ai_api_tool/awareness/control/machine_click/proc/describe_outcome(datum/ai_api_brain/brain, obj/machinery/target, datum/ai_api_click_snapshot/before, click)
	var/shown_name = strip_html_simple(before.machine_name, AI_API_AWARE_MAX_QUERY_LENGTH)
	var/list/changes = before.describe_changes(target)
	if(length(changes))
		return success("You [click_names[click]] the [shown_name]: [changes.Join("; ")].")
	if(before.started_switching(target))
		return success("You [click_names[click]] the [shown_name]. It started to move and takes about a second. Look again to see its new state.")
	if(length(brain?.tool_feedback?.lines))
		return error("You [click_names[click]] the [shown_name] but nothing visible changed. The game messages below say why.")
	return error("You [click_names[click]] the [shown_name] but nothing visible changed. [get_nothing_causes(target)] It may also have had an effect out of sight: look again to check.")

/// Returns the likely reasons a click did nothing, for a machine that gave no message.
/datum/ai_api_tool/awareness/control/machine_click/proc/get_nothing_causes(obj/machinery/target)
	if(!(target.interaction_flags_machine & INTERACT_MACHINE_ALLOW_SILICON))
		return "It has no wireless controls: someone with hands must operate it, so ask a cyborg or a crew member."
	return "Likely causes: it has no power, it is broken, AI control of it is disabled, you lack access, or this kind of click does nothing to it."

/// Clicks a machine in view of the AI's eye with the AI's own click, for machines with no interface of their own.
/datum/ai_api_tool/awareness/control/machine_click/ai_click
	name = "ai_click"
	description = "Click a machine your eye can see, exactly as the AI's mouse does, for machines with no interface: toggle an emitter or digital valve, press a wall button such as a radiation shutter or supermatter ejection button, set off or reset a fire alarm, open or close a firelock (all with click). Says what visibly changed. Machines with an interface need open_interface instead. Manual valves and hand-only machines need a cyborg or crew."
	/// The click kinds with what each does, for the model.
	var/click_help = "click: the default action (press a button, toggle an emitter, fire alarm or firelock). shift, ctrl and alt: the AI's modifier clicks, for example ctrl toggles a turret or an atmospherics pump and shift opens an airlock."

/datum/ai_api_tool/awareness/control/machine_click/ai_click/build_input_schema()
	return make_schema(list(
		"target" = text_property("Name of the machine, as shown by look or search_view.", AI_API_AWARE_MAX_QUERY_LENGTH),
		"click" = choice_property(click_help, assoc_to_keys(click_names)),
	), list("target", "click"))

/datum/ai_api_tool/awareness/control/machine_click/ai_click/press(mob/living/silicon/user, obj/machinery/target, click)
	var/mob/living/silicon/ai/ai = user
	switch(click)
		if(AI_API_CLICK_PLAIN)
			target.attack_ai(ai)
		if(AI_API_CLICK_SHIFT)
			target.AIShiftClick(ai)
		if(AI_API_CLICK_CTRL)
			target.AICtrlClick(ai)
		if(AI_API_CLICK_ALT)
			ai.ai_base_click_alt(target)
		if(AI_API_CLICK_CTRL_SHIFT)
			target.AICtrlShiftClick(ai)
