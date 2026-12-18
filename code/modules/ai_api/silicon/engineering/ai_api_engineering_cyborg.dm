/**
 * What a Claude-controlled cyborg reads of atmospherics and the supermatter. The AI's engineering tools with the cyborg as the viewer:
 * its scan uses its own eyes (see cyborg/senses/ai_api_cyborg_senses_body.dm) and the problem checks are its body's.
 */

/// Reads the gas of something the cyborg sees.
/datum/ai_api_tool/awareness/engineering/atmos_scan/cyborg
	name = "cyborg_atmos_scan"
	description = "Read the gas of something you can see, like an analyzer: pressure, temperature, gas shares. Target is an atmos device name (one reading per port) or an area name for its air alarm."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"

/datum/ai_api_tool/awareness/engineering/atmos_scan/cyborg/get_target_hint()
	return "Call cyborg_search with query \"pipe\", \"canister\" or \"pump\" for exact names, or give an area name."

/// Traces what an atmos device the cyborg sees connects to.
/datum/ai_api_tool/awareness/engineering/pipe_trace/cyborg
	name = "cyborg_pipe_trace"
	description = "Trace an atmos device: per port, its pipe network and the devices on it with settings and linked networks. Give port to follow one network."
	trace_name = "cyborg_pipe_trace"
	vents_name = "cyborg_pipe_vents"
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"

/datum/ai_api_tool/awareness/engineering/pipe_trace/cyborg/get_target_hint()
	return "Call cyborg_search with query \"pump\", \"pipe\", \"vent\" or \"valve\" for exact names."

/// Lists the vents and scrubbers on a pipe network the cyborg sees.
/datum/ai_api_tool/awareness/engineering/pipe_trace/vents/cyborg
	name = "cyborg_pipe_vents"
	description = "List the vents and scrubbers on a pipe network: handle, (x,y), area and state, nearest first. Give a device or pipe on it. Filter by area; long lists come in pages."
	trace_name = "cyborg_pipe_trace"
	vents_name = "cyborg_pipe_vents"
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"

/datum/ai_api_tool/awareness/engineering/pipe_trace/vents/cyborg/get_target_hint()
	return "Call cyborg_search with query \"pump\", \"pipe\" or \"valve\" for exact names."

/// Reads the supermatter crystal the cyborg sees.
/datum/ai_api_tool/awareness/engineering/supermatter_status/cyborg
	name = "cyborg_supermatter_status"
	description = "Read a supermatter crystal you can see: integrity, power, temperature and damage limit, pressure, gas shares, delamination and trend since your last call."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
	requires_sight = TRUE
