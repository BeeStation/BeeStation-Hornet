/// Takes a picture at the eye with the AI camera, as the take image button and a click do.
/datum/ai_api_tool/awareness/control/take_photo
	name = "take_photo"
	description = "Take a photo of the area at your eye with your AI camera. You cannot see the image, only the text description of what it shows. Stored for list_photos."

/datum/ai_api_tool/awareness/control/take_photo/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_control_problem(ai)
	if(!problem && !ai.aicamera)
		problem = "You have no AI camera."
	if(!problem && world.time <= ai.next_move)
		problem = "You are acting too fast. Try again in a moment."
	var/turf/target = get_turf(ai.eyeobj)
	if(!problem && (!target || !GLOB.cameranet.checkTurfVis(target)))
		problem = "Your eye is on a tile the cameras do not show. Move it with camera_goto to a camera-covered tile."
	if(!problem && ai.aicamera.blending)
		problem = "Your camera is still processing the last photo."
	if(problem)
		return error(problem)
	var/obj/item/camera/siliconcam/camera = ai.aicamera
	var/stored_before = length(camera.stored)
	if(!camera.in_camera_mode)
		camera.camera_mode_on(ai)
	camera.camera_mode_off(ai)
	usr = ai
	camera.captureimage(target, ai, null, camera.picture_size_x - 1, camera.picture_size_y - 1)
	if(length(camera.stored) <= stored_before)
		return error("The camera took no photo. Its storage may be full; try again in a moment.")
	return success("Photo [length(camera.stored)] taken. [describe_photo(camera.stored[length(camera.stored)])]")

/// Returns the text the model gets about a picture: what it says it shows, and who is in it.
/datum/ai_api_tool/awareness/control/take_photo/proc/describe_photo(datum/picture/picture)
	var/list/lines = list(picture.picture_desc)
	var/list/names = list()
	for(var/mob/seen as anything in picture.mobs_seen)
		names += "[seen.name]"
	if(length(names))
		lines += "In frame: [english_list(names)]."
	return copytext(strip_markup(jointext(lines, " ")), 1, AI_API_CONTROL_MAX_PHOTO_TEXT + 1)

/// Lists the photos the AI camera holds.
/datum/ai_api_tool/awareness/control/list_photos
	name = "list_photos"
	description = "List the most recent photos in your AI camera with their descriptions."

/datum/ai_api_tool/awareness/control/list_photos/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	if(!ai.aicamera)
		return error("You have no AI camera.")
	var/list/stored = ai.aicamera.stored
	if(!length(stored))
		return success("No photos saved.")
	var/first = max(1, length(stored) - AI_API_CONTROL_MAX_LISTED_PHOTOS + 1)
	var/list/lines = list("[length(stored)] photos, showing [first] to [length(stored)].")
	for(var/index in first to length(stored))
		var/datum/picture/picture = stored[index]
		lines += "[index]: [picture.picture_name]. [copytext(strip_markup(picture.picture_desc), 1, AI_API_CONTROL_MAX_PHOTO_TEXT + 1)]"
	return success(lines.Join("\n"))
