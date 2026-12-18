/**
 * The power tools for a Claude-controlled cyborg: the same tools as the AI's, with the cyborg as the viewer.
 *
 * It sees with its own eyes (see cyborg/senses/), so it reads the cables and machines around it, not what the cameras show.
 */

/// Traces the power net of a machine or cable the cyborg sees.
/datum/ai_api_tool/awareness/power/trace/cyborg
	name = "cyborg_power_trace"
	description = "Trace the power net of a power machine you can see, or of the cable on a tile by direction. Shows supply, load, producers, consumers and whether it reaches the main grid. Read-only."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
	move_hint = "Walk with cyborg_move_to"

/// Lists the cables the cyborg sees, their nets and the loose ends.
/datum/ai_api_tool/awareness/power/cable_scan/cyborg
	name = "cyborg_cable_scan"
	description = "List the power cables you can see: nets with their machines, loose ends (a break is two facing loose ends) and each piece's position and links. Hidden under floor tiles. Net ids stay stable. Read-only."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
	move_hint = "Walk with cyborg_move_to"

/// Reads a solar control console the cyborg sees.
/datum/ai_api_tool/awareness/power/solar_status/cyborg
	name = "cyborg_solar_status"
	description = "Read a solar control console you can see: output, capacity, linked panels and tracker, tracking mode, angle, and why nothing is linked if so. Optional name; defaults to the nearest console. Read-only."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
	move_hint = "Walk with cyborg_move_to"
