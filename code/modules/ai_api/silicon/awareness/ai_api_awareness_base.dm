/**
 * Shared checks for the tools that let the AI see and move through the station.
 *
 * Every tool goes through the procs the player AI uses, so the same restrictions apply.
 * Not offered to the model itself, only its subtypes are.
 */
/datum/ai_api_tool/awareness
	/// The kind of silicon this tool serves. The cyborg's tools override it.
	var/viewer_type = /mob/living/silicon/ai
	/// What the model is told when the brain has no body of viewer_type.
	var/missing_body_text = "You have no AI body."
	/// Words before the area name that say where the viewer is looking from.
	var/location_prefix = "Eye in"

/// Returns the AI the brain plays, or null if it does not play one.
/datum/ai_api_tool/awareness/proc/get_ai(datum/ai_api_brain/brain)
	if(!istype(brain, /datum/ai_api_brain/ai))
		return null
	var/datum/ai_api_brain/ai/ai_brain = brain
	if(!istype(ai_brain.pawn, /mob/living/silicon/ai))
		return null
	return ai_brain.pawn

/// Returns the silicon the brain plays if it is of the type this tool serves (the AI for the AI's tools, a cyborg for the cyborg's), or null.
/datum/ai_api_tool/awareness/proc/get_viewer(datum/ai_api_brain/brain)
	var/mob/living/silicon/viewer = brain.pawn
	if(!istype(viewer, viewer_type))
		return null
	return viewer

/// Returns why the silicon cannot use the station's systems right now, or null if it can. need_eye is also true for tools that use the camera eye or the cyborg's sight.
/datum/ai_api_tool/awareness/proc/get_problem(mob/living/silicon/viewer, need_eye = TRUE)
	return viewer.ai_api_problem(need_eye)

/// Returns the cameras the AI can use, as an assoc list of c_tag to camera sorted by c_tag. The first camera wins a repeated c_tag.
/datum/ai_api_tool/awareness/proc/get_usable_cameras(mob/living/silicon/ai/ai)
	var/list/by_tag = list()
	for(var/obj/machinery/camera/camera as anything in GLOB.cameranet.cameras)
		if(!camera.c_tag || by_tag[camera.c_tag])
			continue
		if(!(is_station_level(camera.z) || is_mining_level(camera.z)))
			continue
		if(!camera.can_use() || !length(camera.network & ai.network))
			continue
		by_tag[camera.c_tag] = camera
	var/list/sorted = list()
	for(var/tag in sort_list(assoc_to_keys(by_tag)))
		sorted[tag] = by_tag[tag]
	return sorted

/// Returns the entries of names that match the query: the exact name alone if there is one (ignoring case), else every name starting with the query.
/datum/ai_api_tool/awareness/proc/find_matches(list/names, query)
	var/lowered = lowertext(query)
	var/list/prefixed = list()
	for(var/name as anything in names)
		var/lowered_name = lowertext(name)
		if(lowered_name == lowered)
			return list(name)
		if(findtext(lowered_name, lowered) == 1)
			prefixed += name
	return prefixed

/// Returns the entries of matches as text, capped, for an error the model can act on.
/datum/ai_api_tool/awareness/proc/describe_candidates(list/matches)
	var/list/shown = list()
	for(var/i in 1 to min(length(matches), AI_API_AWARE_MAX_CANDIDATES))
		shown += matches[i]
	var/more = length(matches) - length(shown)
	return "[english_list(shown)][more > 0 ? " and [more] more" : ""]"

/// Removes html tags and entities from examine and similar text.
/datum/ai_api_tool/awareness/proc/strip_markup(text)
	var/static/regex/tag_regex = regex("<\[^>]*>", "g")
	return trim(html_decode(tag_regex.Replace("[text]", "")))

/// Returns the name of the area the silicon sees from, with the tile as "(x,y)": the AI's eye, or the cyborg itself.
/datum/ai_api_tool/awareness/proc/get_eye_area_name(mob/living/silicon/viewer)
	var/atom/origin = viewer.ai_api_view_origin()
	return "[get_area_name(origin, TRUE) || "nowhere"] [ai_api_coord_text(origin)]"
