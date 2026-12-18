/**
 * What a Claude-controlled cyborg reads of atmospherics and the supermatter. The AI's engineering tools with the cyborg as the viewer:
 * its scan uses its own eyes (see cyborg/senses/ai_api_cyborg_senses_body.dm) and the problem checks are its body's.
 */

/// Reads the gas of something the cyborg sees.
/datum/ai_api_tool/awareness/engineering/atmos_scan/cyborg
	name = "cyborg_atmos_scan"
	description = "Read the gas of something you can see, like an analyzer: pressure, temperature and the share of each gas. Target is the name of a canister, pipe, pump, vent or other atmos device (a device with several ports gives a reading per port), or an area name for the reading of its air alarm. Use cyborg_look or cyborg_search for names. You see no further than a player cyborg's screen."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"

/datum/ai_api_tool/awareness/engineering/atmos_scan/cyborg/get_target_hint()
	return "Call cyborg_search with query \"pipe\", \"canister\" or \"pump\" for exact names, or give an area name."

/// Traces what an atmos device the cyborg sees connects to.
/datum/ai_api_tool/awareness/engineering/pipe_trace/cyborg
	name = "cyborg_pipe_trace"
	description = "Trace what an atmos device connects to. Give the name of a pump, filter, mixer, valve, vent, scrubber, connector, meter or pipe you can see. For each port you get the pipe network on it, and the named devices on that network with their settings (on or off, target pressure or rate, filtered gas), nearest first. Use cyborg_look or cyborg_search for names."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"

/datum/ai_api_tool/awareness/engineering/pipe_trace/cyborg/get_target_hint()
	return "Call cyborg_search with query \"pump\", \"pipe\", \"vent\" or \"valve\" for exact names."

/// Reads the supermatter crystal the cyborg sees.
/datum/ai_api_tool/awareness/engineering/supermatter_status/cyborg
	name = "cyborg_supermatter_status"
	description = "Read a supermatter crystal you can see: integrity, internal power, gas temperature and its damage limit, chamber pressure, gas shares, whether it is delaminating, and the trend since your last call. You must be able to see the crystal."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
	requires_sight = TRUE
