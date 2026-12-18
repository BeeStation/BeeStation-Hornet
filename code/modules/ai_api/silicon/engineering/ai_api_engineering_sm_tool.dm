/**
 * The supermatter startup checklist.
 *
 * Inspects the real engine around the crystal, found by following its pipe networks, and returns every startup step as
 * DONE, MISSING or WARNING with the machine, its coordinates and the fix. The first MISSING step is marked NEXT.
 * Shares the crystal lookup of supermatter_status, so it reads the same crystals.
 */
/datum/ai_api_tool/awareness/engineering/supermatter_status/checklist
	name = "supermatter_checklist"
	description = "Check the whole supermatter engine against its startup steps in order. Each step is DONE, MISSING or WARNING with machines, (x,y) and fix; first MISSING is NEXT. Run it before, during and after setup. Optional name: part of the area name."
	/// Whether fixes name cyborg tools. The cyborg's tool sets it.
	var/for_cyborg = FALSE

/datum/ai_api_tool/awareness/engineering/supermatter_status/checklist/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/viewer = get_ready_viewer(brain)
	if(istype(viewer, /datum/ai_api_tool_result))
		return viewer
	var/list/crystals = get_crystals(viewer)
	if(!length(crystals))
		return error(requires_sight ? "No supermatter crystal is in your view. Walk to the crystal's room with cyborg_move_to and try again." : "The supermatter monitor shows no crystals: none exists on the station, or none is linked to the monitor.")
	var/query = get_text_arg(input, "name", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(query)
		crystals = filter_crystals(crystals, query)
		if(!length(crystals))
			return error("No crystal matches \"[query]\". Call again without name to check the first one.")
	return success(check_crystal(crystals[crystals[1]], viewer))

/// Returns the checklist text of one crystal's engine.
/datum/ai_api_tool/awareness/engineering/supermatter_status/checklist/proc/check_crystal(obj/machinery/power/supermatter_crystal/crystal, mob/viewer)
	var/datum/ai_api_sm_engine/engine = new(crystal)
	var/datum/ai_api_sm_checker/checker = new(engine, for_cyborg, ai_api_handle_table_of(viewer))
	checker.run_checks()
	return checker.render()

/// The same checklist for a cyborg: it must see the crystal, and fixes name the cyborg's tools.
/datum/ai_api_tool/awareness/engineering/supermatter_status/checklist/cyborg
	name = "cyborg_supermatter_checklist"
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
	requires_sight = TRUE
	for_cyborg = TRUE
