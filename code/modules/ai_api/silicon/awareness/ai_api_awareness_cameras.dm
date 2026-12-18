/// Lists the cameras the AI can use, grouped by area.
/datum/ai_api_tool/awareness/camera_list
	name = "camera_list"
	description = "List working cameras by area. A camera id is its name."

/datum/ai_api_tool/awareness/camera_list/build_input_schema()
	return make_schema(list("area_filter" = text_property("Text the area name must contain.", AI_API_AWARE_MAX_QUERY_LENGTH)))

/datum/ai_api_tool/awareness/camera_list/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_problem(ai)
	if(problem)
		return error(problem)
	var/area_filter = lowertext(get_text_arg(input, "area_filter", AI_API_AWARE_MAX_QUERY_LENGTH))
	var/list/cameras = get_usable_cameras(ai)
	var/list/tags_by_area = list()
	var/shown = 0
	var/skipped = 0
	for(var/tag in cameras)
		var/area_name = get_area_name(cameras[tag], TRUE)
		if(area_filter && !findtext(lowertext(area_name), area_filter))
			continue
		if(shown >= result_cap(AI_API_AWARE_MAX_CAMERAS))
			skipped++
			continue
		LAZYADD(tags_by_area[area_name], tag)
		shown++
	if(!shown)
		return error(area_filter ? "No working camera is in an area containing \"[area_filter]\". Call camera_list without area_filter to see all areas." : "You have no working cameras to view. The camera network may be down.")
	var/list/lines = list()
	for(var/area_name in sort_list(assoc_to_keys(tags_by_area)))
		lines += "[area_name]: [tags_by_area[area_name].Join("; ")]"
	if(skipped)
		lines += "...and [skipped] more cameras. Use area_filter to see them."
		add_large_search_hint(lines, "cameras", skipped)
	return success(lines.Join("\n"))

/// Moves the AI's eye to a camera, as clicking it in the camera list does.
/datum/ai_api_tool/awareness/camera_goto
	name = "camera_goto"
	description = "Move your eye to a camera id, an area (its first working camera) or camera-covered coordinates \"x,y\". Returns where you end up."

/datum/ai_api_tool/awareness/camera_goto/build_input_schema()
	return make_schema(list("target" = text_property("\"x,y\", camera id or area name; unique prefix works.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("target"))

/datum/ai_api_tool/awareness/camera_goto/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_problem(ai)
	if(problem)
		return error(problem)
	var/target = get_text_arg(input, "target", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!target)
		return error("No target was given. Set target to a camera id or area name from camera_list.")
	var/turf/eye_turf = get_turf(ai.eyeobj)
	var/turf/spot = ai_api_parse_coords(target, eye_turf?.z)
	if(spot)
		return go_to_coords(ai, spot)
	var/list/cameras = get_usable_cameras(ai)
	var/list/matches = find_matches(assoc_to_keys(cameras), target)
	if(!length(matches))
		return go_to_area(ai, cameras, target)
	if(length(matches) > 1)
		return error("\"[target]\" matches several cameras: [describe_candidates(matches)]. Use a longer or exact id.")
	return move_to(ai, cameras[matches[1]])

/// Moves the eye onto the tile if a camera covers it, else says the nearest covered tile.
/datum/ai_api_tool/awareness/camera_goto/proc/go_to_coords(mob/living/silicon/ai/ai, turf/spot)
	if(ai_api_move_eye_to(ai, spot))
		return success("Eye now at [ai_api_coord_text(spot)] in [get_area_name(spot, TRUE)].")
	var/turf/nearest = ai_api_nearest_covered_turf(spot)
	if(!nearest)
		return error("No camera covers [ai_api_coord_text(spot)] or anything within [AI_API_COORD_NEAREST_COVERED_RANGE] tiles of it. Use camera_list to find a covered area.")
	return error("No camera covers [ai_api_coord_text(spot)]. The nearest covered tile is [ai_api_coord_text(nearest)] in [get_area_name(nearest, TRUE)]: call camera_goto with that.")

/// Moves the eye to the first camera of the area that best matches the name.
/datum/ai_api_tool/awareness/camera_goto/proc/go_to_area(mob/living/silicon/ai/ai, list/cameras, area_query)
	var/list/cameras_by_area = list()
	for(var/tag in cameras)
		var/area_name = get_area_name(cameras[tag], TRUE)
		if(!cameras_by_area[area_name])
			cameras_by_area[area_name] = cameras[tag]
	var/list/matches = find_matches(assoc_to_keys(cameras_by_area), area_query)
	if(!length(matches))
		return error("No working camera or area is called \"[area_query]\". Call camera_list for valid names[length(cameras) ? ", for example [describe_candidates(assoc_to_keys(cameras))]" : ""].")
	if(length(matches) > 1)
		return error("\"[area_query]\" matches several areas: [describe_candidates(matches)]. Use a longer or exact area name.")
	return move_to(ai, cameras_by_area[matches[1]])

/// Switches the AI to the camera and reports where it is looking.
/datum/ai_api_tool/awareness/camera_goto/proc/move_to(mob/living/silicon/ai/ai, obj/machinery/camera/camera)
	if(!ai.switchCamera(camera))
		return error("Could not move your eye to [camera.c_tag]: the camera is not usable right now (broken, off or on a network you cannot reach). Pick another from camera_list.")
	return success("Now viewing [camera.c_tag] in [get_eye_area_name(ai)].")
