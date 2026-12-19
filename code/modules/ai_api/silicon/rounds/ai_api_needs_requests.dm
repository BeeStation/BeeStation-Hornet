/**
 * Requests on the needs board.
 *
 * A general call for help, or a request that names a cyborg, becomes a need of kind AI_API_NEED_REQUEST. The place is only filled
 * in when the silicon could fairly know where the speaker is. Otherwise the need says the location is unknown, so the cyborg asks.
 */

/datum/ai_api_needs_board
	/// Assoc list of lowercase speaker name to list(world.time of their last request, weakref of its need).
	var/list/request_log = list()

/datum/ai_api_need
	/// Weakref of the person who asked. Only the game's own check reads it, so it never tells a cyborg where they are.
	var/datum/weakref/request_speaker
	/// What the game can check about this request: one of the AI_API_REQUEST_CHECK_* kinds.
	var/request_check = AI_API_REQUEST_CHECK_NONE
	/// Weakref of the area a power request is about.
	var/datum/weakref/request_area
	/// Weakref of the brain the request is shown to first, or null.
	var/datum/weakref/preferred_for
	/// world.time until which only preferred_for is offered the need.
	var/preferred_until = 0
	/// TRUE once a job was opened for the claim.
	var/job_opened = FALSE

/// Shows the need to this brain only, for AI_API_REQUEST_PREFERENCE_TIME. Does nothing if another brain already has it.
/datum/ai_api_need/proc/prefer(datum/ai_api_brain/brain)
	if(preferred_until > world.time)
		return
	preferred_for = WEAKREF(brain)
	preferred_until = world.time + AI_API_REQUEST_PREFERENCE_TIME

/// Returns TRUE if the brain has first call on the need right now.
/datum/ai_api_need/proc/is_preferred_for(datum/ai_api_brain/asker)
	return !!asker && preferred_until > world.time && preferred_for?.resolve() == asker

/// Returns TRUE if the brain may be offered the need: nobody has first call on it, or the brain does.
/datum/ai_api_need/proc/is_open_to(datum/ai_api_brain/asker)
	return preferred_until <= world.time || is_preferred_for(asker)

/// Returns TRUE if the request is dealt with: a hurt person is in a sleeper or above the health bar, or the area has power. Otherwise FALSE.
/datum/ai_api_need/proc/is_request_resolved()
	switch(request_check)
		if(AI_API_REQUEST_CHECK_PERSON)
			return is_person_treated(request_speaker?.resolve())
		if(AI_API_REQUEST_CHECK_POWER)
			var/area/target_area = request_area?.resolve()
			return !!target_area?.powered(AREA_USAGE_EQUIP)
	return FALSE

/// Returns TRUE if the person is in a sleeper or above AI_API_REQUEST_HEALTHY_PERCENT of their health. The dead are not treated.
/datum/ai_api_need/proc/is_person_treated(mob/living/person)
	if(!istype(person) || person.stat == DEAD || !person.maxHealth)
		return FALSE
	if(istype(person.loc, /obj/machinery/sleeper))
		return TRUE
	return (100 * person.health / person.maxHealth) > AI_API_REQUEST_HEALTHY_PERCENT

/// Returns TRUE if this speaker raised a request need less than AI_API_REQUEST_DEDUPE_TIME ago.
/datum/ai_api_needs_board/proc/has_recent_request(speaker_key)
	var/list/entry = request_log[speaker_key]
	return !!entry && world.time - entry[1] < AI_API_REQUEST_DEDUPE_TIME

/// Returns the need the speaker's last request raised, or null if it is gone.
/datum/ai_api_needs_board/proc/get_request_need(speaker_key)
	var/list/entry = request_log[speaker_key]
	var/datum/weakref/need_ref = entry?[2]
	return need_ref?.resolve()

/// Forgets requests that are too old to matter for the duplicate check.
/datum/ai_api_needs_board/proc/prune_request_log()
	for(var/speaker_key in request_log.Copy())
		if(!has_recent_request(speaker_key))
			request_log -= speaker_key

/**
 * Adds the need for a request. Returns it, or null if the board refused it.
 *
 * target is the speaker when the silicon may know where they are, or null when it may not. speaker is who really asked,
 * kept only for the game's check of the claim.
 */
/datum/ai_api_needs_board/proc/add_request(speaker_key, summary, atom/target, list/models, mob/speaker, check_kind)
	prune_request_log()
	var/datum/ai_api_need/need = add_need(AI_API_NEED_REQUEST, summary, target, models, TRUE, AI_API_REQUEST_LIFETIME)
	if(!need)
		return null
	need.request_speaker = WEAKREF(speaker)
	need.request_check = check_kind
	if(check_kind == AI_API_REQUEST_CHECK_POWER)
		need.request_area = WEAKREF(get_area(speaker))
	request_log[speaker_key] = list(world.time, WEAKREF(need))
	return need

/// Returns the text with the characters that could break a line out of an event removed, cut to max_length.
/proc/ai_api_request_clean(text, max_length)
	text = html_decode("[text]")
	for(var/unsafe in list("<", ">", "\"", "&", "\n", ascii2text(13), "\t"))
		text = replacetext(text, unsafe, " ")
	return copytext(trim(text), 1, max_length + 1)

/// Returns TRUE if a request that names this silicon should still go on the board. The AI answers such requests itself.
/datum/ai_api_brain/silicon/proc/addressed_request_makes_need()
	return FALSE

/datum/ai_api_brain/cyborg/addressed_request_makes_need()
	return TRUE

/// Returns TRUE if the silicon could fairly know where the person is: they are in its sight.
/datum/ai_api_brain/silicon/proc/can_place_speaker(mob/source)
	return !QDELETED(pawn) && source.invisibility <= pawn.see_invisible && (source in view(AI_API_CYBORG_SIGHT_RANGE, pawn))

/// The AI knows where someone is when a camera sees them, or their suit sensors give coordinates.
/datum/ai_api_brain/ai/can_place_speaker(mob/source)
	var/turf/spot = get_turf(source)
	if(spot && GLOB.cameranet.checkTurfVis(spot))
		return TRUE
	return ishuman(source) && get_crew_sensor_level(source) >= SENSOR_COORDS

/// Returns TRUE if a line with these words should go on the board: a general call, or a request that names a cyborg.
/datum/ai_api_brain/silicon/proc/wants_request_need(list/words, addressed)
	if(addressed)
		return addressed_request_makes_need()
	if(ai_api_words_have_any(words, AI_API_REQUEST_AI_ROLE_WORDS))
		return FALSE
	return ai_api_words_have_any(words, AI_API_REQUEST_HELP_PHRASES) || ai_api_words_have_any(words, AI_API_REQUEST_CYBORG_ROLE_WORDS)

/// Returns the one-line summary of a request: who asked and a short quote, and a note when their place is unknown.
/datum/ai_api_brain/silicon/proc/build_request_summary(mob/source, raw_message, placed)
	var/name = ai_api_request_clean(source.real_name || source.name, AI_API_REQUEST_MAX_NAME)
	var/quote = ai_api_request_clean(raw_message, AI_API_REQUEST_MAX_QUOTE)
	return "[name] says '[quote]'[placed ? "" : AI_API_REQUEST_LOCATION_UNKNOWN]"

/// Puts a request on the needs board when it should be there. Returns the need, or null.
/datum/ai_api_brain/silicon/proc/raise_request_need(atom/movable/speaker, raw_message)
	var/mob/source = get_real_speaker(speaker)
	if(!ismob(source) || issilicon(source))
		return null
	var/list/words = ai_api_request_words(raw_message)
	if(!wants_request_need(words, words_address_me(words)))
		return null
	var/datum/ai_api_needs_board/board = SSai_api.get_needs_board()
	var/speaker_key = LOWER_TEXT(ai_api_request_clean(source.real_name || source.name, AI_API_REQUEST_MAX_NAME))
	var/datum/ai_api_need/need
	if(board.has_recent_request(speaker_key))
		need = board.get_request_need(speaker_key)
	else
		var/placed = can_place_speaker(source)
		need = board.add_request(speaker_key, build_request_summary(source, raw_message, placed), placed ? source : null, ai_api_request_models(raw_message), source, ai_api_request_check_kind(raw_message))
	if(need && names_me_by_name(words) && addressed_request_makes_need())
		need.prefer(src) // The cyborg that was called by name is offered the need first.
	return need
