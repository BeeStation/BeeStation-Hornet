/**
 * The power tools for a Claude-controlled cyborg: the same tools as the AI's, with the cyborg as the viewer.
 *
 * It sees with its own eyes (see cyborg/senses/), so it reads the cables and machines around it, not what the cameras show.
 */

/// Traces the power net of a machine or cable the cyborg sees.
/datum/ai_api_tool/awareness/power/trace/cyborg
	name = "cyborg_power_trace"
	description = "Trace the power net of a visible power machine, or of the cable on a tile by direction: supply, load, producers, consumers, whether it reaches the main grid. Read-only."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
	move_hint = "Walk with cyborg_move_to"

/// Lists the cables the cyborg sees, their nets and the loose ends.
/datum/ai_api_tool/awareness/power/cable_scan/cyborg
	name = "cyborg_cable_scan"
	description = "List visible power cables: nets with machines, loose ends (a break is two facing ones), each piece's position and links. Hidden under floor tiles. Net ids stay stable. Read-only."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
	move_hint = "Walk with cyborg_move_to"

/// Reads a solar control console the cyborg sees.
/datum/ai_api_tool/awareness/power/solar_status/cyborg
	name = "cyborg_solar_status"
	description = "Read a visible solar control console: output, capacity, linked panels and tracker, tracking mode, angle, why nothing is linked. Name optional, default nearest. Read-only."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
	move_hint = "Walk with cyborg_move_to"
