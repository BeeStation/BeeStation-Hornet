/**
 * Shared checks for the tools that let the AI see and move through the station.
 *
 * Every tool goes through the procs the player AI uses, so the same restrictions apply.
 * Not offered to the model itself, only its subtypes are.
 */
/datum/ai_api_tool/awareness

/// Returns the AI the brain plays, or null if it does not play one.
/datum/ai_api_tool/awareness/proc/get_ai(datum/ai_api_brain/brain)
	if(!istype(brain, /datum/ai_api_brain/ai))
		return null
	var/datum/ai_api_brain/ai/ai_brain = brain
	if(!istype(ai_brain.pawn, /mob/living/silicon/ai))
		return null
	return ai_brain.pawn

/// Returns why the AI cannot use the station's systems right now, or null if it can. need_eye is also true for tools that use the camera eye.
/datum/ai_api_tool/awareness/proc/get_problem(mob/living/silicon/ai/ai, need_eye = TRUE)
	if(ai.stat == DEAD)
		return "You are dead."
	if(ai.incapacitated)
		return "You are incapacitated."
	if(!need_eye)
		return null
	if(!isturf(ai.loc))
		return "You are not in your core, so you cannot reach the camera network."
	if(ai.aiRestorePowerRoutine)
		return "Your core has no power and you are on backup battery, so the camera network is offline."
	if(QDELETED(ai.eyeobj))
		return "You have no camera eye right now."
	return null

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

/// Returns the name of the area the AI's eye is in.
/datum/ai_api_tool/awareness/proc/get_eye_area_name(mob/living/silicon/ai/ai)
	return get_area_name(ai.eyeobj, TRUE) || "nowhere"
