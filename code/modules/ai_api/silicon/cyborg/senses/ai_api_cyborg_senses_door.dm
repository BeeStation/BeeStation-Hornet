/**
 * Opens, bolts, electrifies and otherwise controls an airlock a cyborg can see.
 *
 * The cyborg's own click procs forward to the AI's airlock code (code/_onclick/cyborg.dm), so the airlock's own checks
 * apply: access, emagging, wires and power. The click range is the cyborg's wireless range, as for a player cyborg.
 */
/datum/ai_api_tool/awareness/control/door_control/cyborg
	name = "cyborg_door_control"
	description = "Control an airlock you can see via your wireless interface: open, close, bolt, unbolt, electrify, unelectrify, emergency access or bolt lights. Fails if AI control is off, or it is welded, bolted, unpowered, no access or out of range."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."

/datum/ai_api_tool/awareness/control/door_control/cyborg/press_shift(mob/living/silicon/user, obj/machinery/door/airlock/door)
	door.BorgShiftClick(user)

/datum/ai_api_tool/awareness/control/door_control/cyborg/press_ctrl(mob/living/silicon/user, obj/machinery/door/airlock/door)
	door.BorgCtrlClick(user)

/datum/ai_api_tool/awareness/control/door_control/cyborg/press_alt(mob/living/silicon/user, obj/machinery/door/airlock/door)
	door.borg_click_alt(user)

/datum/ai_api_tool/awareness/control/door_control/cyborg/press_ctrl_shift(mob/living/silicon/user, obj/machinery/door/airlock/door)
	door.BorgCtrlShiftClick(user)

/// Toggles the bolt lights through the airlock's own interface action, run by the bridge with the checks of a real interface.
/datum/ai_api_tool/awareness/control/door_control/cyborg/toggle_lights(mob/living/silicon/user, obj/machinery/door/airlock/door)
	var/was_on = door.lights
	var/list/outcome = GLOB.ai_api_ui_bridge.run_action(user, door, AI_API_DOOR_LIGHTS_UI_ACTION, list())
	if(outcome["refused"])
		return error(outcome["refused"])
	if(door.lights == was_on)
		return error("The bolt lights on the [door.name] did not change.")
	return success("Bolt lights on the [door.name] are now [door.lights ? "on" : "off"].")
