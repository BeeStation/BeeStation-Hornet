/**
 * The power tools for a Claude-controlled cyborg: the same tools as the AI's, with the cyborg as the viewer.
 *
 * It sees with its own eyes (see cyborg/senses/), so it reads the cables and machines around it, not what the cameras show.
 */

/// Traces the power net of a machine or cable the cyborg sees.
/datum/ai_api_tool/awareness/power/trace/cyborg
	name = "cyborg_power_trace"
	description = "Trace the power net of something you can see: a power machine by name (APC, SMES, solar control console, solar panel, solar tracker, generator) or the cable on a tile by direction (north, south, east, west or here). Reports supply and load, the producers and consumers on the net, and whether the net reaches the station's main grid. Use it to find why a machine has no power or a solar array is not feeding the grid. Read-only."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
	move_hint = "Walk with cyborg_move_to"

/// Lists the cables the cyborg sees, their nets and the loose ends.
/datum/ai_api_tool/awareness/power/cable_scan/cyborg
	name = "cyborg_cable_scan"
	description = "List the power cables you can see: which nets they form, which named machines sit on each net, the loose ends (a cable end with nothing joined to it: a break shows as two loose ends facing each other), and each cable piece with its position, links and net. You see a few tiles around you, and cables under floor tiles are hidden. Net ids (A, B...) stay the same between calls. Read-only."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
	move_hint = "Walk with cyborg_move_to"

/// Reads a solar control console the cyborg sees.
/datum/ai_api_tool/awareness/power/solar_status/cyborg
	name = "cyborg_solar_status"
	description = "Read a solar control console you can see: its output and capacity, how many panels and which tracker are linked, the tracking mode and the panel angle. If nothing is linked it says why (panels or tracker on another net, or not yet found: use cyborg_interface_action refresh) and whether the console's net reaches the main grid. name is optional: without it the nearest console in view is read. Read-only."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
	move_hint = "Walk with cyborg_move_to"
