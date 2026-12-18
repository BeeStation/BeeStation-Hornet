/**
 * An empty-hand click for a cyborg: what its click does on a machine when no module item is used, which is
 * attack_robot() (code/_onclick/cyborg.dm). Toggles an emitter or digital valve, presses a button, fire alarm or firelock,
 * and refuses machines that need an interface. The cyborg must be next to the machine.
 */
/datum/ai_api_tool/awareness/control/machine_click/cyborg_click
	name = "cyborg_click"
	description = "Click a machine next to you with your empty hand, as a cyborg does with no item active: toggle an emitter or digital valve, press a wall button (radiation shutter, supermatter ejection), set off or reset a fire alarm, open or close a firelock. Says what visibly changed. You must be adjacent: walk there first. Machines with an interface need cyborg_open_interface."
	interface_tool = "cyborg_open_interface"
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."

/datum/ai_api_tool/awareness/control/machine_click/cyborg_click/build_input_schema()
	return make_schema(list("target" = text_property("Name of the machine next to you, as shown by cyborg_look.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("target"))

/datum/ai_api_tool/awareness/control/machine_click/cyborg_click/read_click(list/input)
	return AI_API_CLICK_PLAIN

/datum/ai_api_tool/awareness/control/machine_click/cyborg_click/get_click_problem(mob/living/silicon/user, obj/machinery/target, click)
	. = ..()
	if(.)
		return
	if(!user.Adjacent(target))
		return "You are not next to the [strip_html_simple(target.name, AI_API_AWARE_MAX_QUERY_LENGTH)]. Walk up to it first, for example with cyborg_move_to, then click again."
	return null

/datum/ai_api_tool/awareness/control/machine_click/cyborg_click/press(mob/living/silicon/user, obj/machinery/target, click)
	user.face_atom(target)
	target.attack_robot(user, list())

/datum/ai_api_tool/awareness/control/machine_click/cyborg_click/get_nothing_causes(obj/machinery/target)
	if(!(target.interaction_flags_machine & INTERACT_MACHINE_ALLOW_SILICON))
		return "It has no wireless controls and you have no hands for it: ask a crew member to operate it."
	return ..()
