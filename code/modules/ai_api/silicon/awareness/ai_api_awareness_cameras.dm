/// Lists the cameras the AI can use, grouped by area.
/datum/ai_api_tool/awareness/camera_list
	name = "camera_list"
	description = "List the working cameras you can view, grouped by area. Each camera id is its name. Use an area filter to narrow the list."

/datum/ai_api_tool/awareness/camera_list/build_input_schema()
	return make_schema(list("area_filter" = text_property("Optional text the area name must contain.", AI_API_AWARE_MAX_QUERY_LENGTH)))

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
		if(shown >= AI_API_AWARE_MAX_CAMERAS)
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
	return success(lines.Join("\n"))

/// Moves the AI's eye to a camera, as clicking it in the camera list does.
/datum/ai_api_tool/awareness/camera_goto
	name = "camera_goto"
	description = "Move your eye to a camera (a camera id from camera_list) or to an area (the first working camera in it). Returns the area you end up in."

/datum/ai_api_tool/awareness/camera_goto/build_input_schema()
	return make_schema(list("target" = text_property("A camera id or an area name. Matched exactly, or by a unique start of the name.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("target"))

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
	var/list/cameras = get_usable_cameras(ai)
	var/list/matches = find_matches(assoc_to_keys(cameras), target)
	if(!length(matches))
		return go_to_area(ai, cameras, target)
	if(length(matches) > 1)
		return error("\"[target]\" matches several cameras: [describe_candidates(matches)]. Use a longer or exact id.")
	return move_to(ai, cameras[matches[1]])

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
