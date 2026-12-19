/// Most cameras the scan regression test visits. Visiting all of them (a few hundred) would make the test slow.
#define AI_API_TEST_SCAN_MAX_CAMERAS 60
/// Furthest an object is placed from the eye, the longest range look scans.
#define AI_API_TEST_SCAN_MAX_DISTANCE 7

/**
 * Regression test for "list index out of bounds" in look (ai_api_awareness_scan.dm) and search_view
 * (collect_all in ai_api_awareness_search.dm), hit live after camera_goto to a camera near the supermatter.
 *
 * Moves the eye to cameras with camera_goto, runs look and search_view at each, and checks that
 * every turf the scans visit gives a distance ring inside the lists they index.
 */
/datum/unit_test/ai_api_tool_scan_ai
	/// The AI the tools act as.
	var/mob/living/silicon/ai/ai
	/// The brain attached to it.
	var/datum/ai_api_brain/ai/brain

/datum/unit_test/ai_api_tool_scan_ai/Run()
	ai = allocate_ai_api_test_ai()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.attach(ai)
	var/datum/ai_api_tool/camera_goto = brain.tools_by_name["camera_goto"]
	var/list/cameras = list()
	for(var/obj/machinery/camera/camera as anything in GLOB.cameranet.cameras)
		if(camera.c_tag && length(cameras) < AI_API_TEST_SCAN_MAX_CAMERAS)
			cameras += camera
	TEST_ASSERT(length(cameras), "The test map needs cameras for this test.")
	// Objects around the first camera's turf at each distance, so every ring holds something.
	place_ring_objects(get_turf(cameras[1]))
	for(var/obj/machinery/camera/camera as anything in cameras)
		var/datum/ai_api_tool_result/moved = run_named_tool(camera_goto, list("target" = camera.c_tag))
		if(moved.is_error)
			continue // Several cameras can share a name prefix: camera_goto then rightly refuses.
		check_scans(camera)
	// The map edge case: the eye on the corner turf.
	ai.eyeobj.setLoc(locate(1, 1, ai.eyeobj.z))
	check_scans(null)

/datum/unit_test/ai_api_tool_scan_ai/Destroy()
	brain?.detach("the test finished")
	return ..()

/// Runs one tool through the brain's run_tool().
/datum/unit_test/ai_api_tool_scan_ai/proc/run_named_tool(datum/ai_api_tool/tool, list/input)
	return brain.run_tool(list("type" = "tool_use", "id" = "test", "name" = tool.name, "input" = input))

/// Places an object at every distance from 1 to the scan limit, east of the turf.
/datum/unit_test/ai_api_tool_scan_ai/proc/place_ring_objects(turf/origin)
	for(var/distance in 1 to AI_API_TEST_SCAN_MAX_DISTANCE)
		var/turf/target = locate(origin.x + distance, origin.y, origin.z)
		if(target)
			allocate(/obj/machinery/recharger, target)

/// Runs look and search_view at the eye's position and checks the ring of every turf they would scan.
/datum/unit_test/ai_api_tool_scan_ai/proc/check_scans(obj/machinery/camera/camera)
	var/turf/center = get_turf(ai.eyeobj)
	var/where = "at [center.x],[center.y],[center.z][camera ? " (camera [camera.c_tag])" : ""]"
	check_rings(center, AI_API_AWARE_LOOK_MAX_RANGE, where)
	check_rings(center, AI_API_AWARE_SEARCH_MAX_RANGE, where)
	for(var/tool_name in list("look", "search_view"))
		var/datum/ai_api_tool/tool = brain.tools_by_name[tool_name]
		for(var/list/input in list(list(), list("range" = AI_API_AWARE_LOOK_MAX_RANGE), list("query" = "a", "range" = AI_API_AWARE_SEARCH_MAX_RANGE)))
			var/datum/ai_api_tool_result/result = run_named_tool(tool, input)
			if(findtext(result.text, AI_API_TEST_BUG_WORDING))
				Fail("[tool_name] runtimed [where] with input [json_encode(input)].", __FILE__, __LINE__)

/// Checks that min(get_dist, range) + 1 is a valid index into a list of range + 1 entries for every turf of the block the scans iterate.
/datum/unit_test/ai_api_tool_scan_ai/proc/check_rings(turf/center, range, where)
	for(var/turf/seen as anything in RANGE_TURFS(range, center))
		var/ring = clamp(get_dist(center, seen), 0, range) + 1 // As ai_api_scan/ring_index: get_dist of a turf with itself is -1.
		if(ring < 1 || ring > range + 1 || ring != round(ring))
			Fail("Scan range [range] [where]: turf [seen.x],[seen.y],[seen.z] gives ring [ring] (get_dist [get_dist(center, seen)]), outside 1 to [range + 1].", __FILE__, __LINE__)
			return

#undef AI_API_TEST_SCAN_MAX_CAMERAS
#undef AI_API_TEST_SCAN_MAX_DISTANCE
