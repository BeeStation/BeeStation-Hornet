/**
 * What an idle cyborg does with the needs board: it is offered the nearest open need that fits its model,
 * sees the top few in its context, and takes one with cyborg_take_need.
 */

/// world.time the cyborg was last offered a need, or 0.
/datum/ai_api_brain/cyborg/var/last_need_offer_time = 0

/// Returns the name of the cyborg's model, such as "Medical", or null.
/datum/ai_api_brain/cyborg/proc/get_model_name()
	var/mob/living/silicon/robot/robot_pawn = pawn
	return robot_pawn?.model?.name

/// Offers an idle cyborg the nearest open need that fits its model, as an event, once in a while.
/datum/ai_api_brain/cyborg/proc/maybe_offer_need()
	if(is_default_model() || !idle_since || world.time - idle_since < AI_API_NEEDS_OFFER_DELAY)
		return
	if(last_need_offer_time && world.time - last_need_offer_time < AI_API_NEEDS_OFFER_REPEAT)
		return
	var/datum/ai_api_needs_board/board = SSai_api.get_needs_board()
	board.refresh_if_due()
	var/list/open = board.get_open_needs(get_model_name(), get_turf(pawn), 1, src)
	var/duties_text = get_duties_section()
	if(!length(open) && !length(get_duty_texts()))
		return
	last_need_offer_time = world.time
	var/need_text = ""
	if(length(open))
		var/datum/ai_api_need/offered = open[1]
		need_text = " Nearest open need: [describe_need(offered)]. Take it with cyborg_take_need(\"[offered.id]\"), or skip it if your laws or your AI say otherwise."
	queue_event(AI_API_EVENT_SYSTEM, "You are idle. [length(get_duty_texts()) ? "[duties_text]." : ""][need_text] Say one line on Binary when you start and one when you finish, nothing in between.")

/// Returns the need as an escaped line with its distance, such as "N3 medical: Pat is critical in Cargo (12 tiles)".
/datum/ai_api_brain/cyborg/proc/describe_need(datum/ai_api_need/need)
	var/distance = need.get_distance_from(get_turf(pawn))
	var/distance_text = distance == INFINITY ? "" : " ([distance] tiles)"
	return escape_untrusted_text("[need.describe()][distance_text]", AI_API_NEEDS_MAX_SUMMARY + AI_API_ROUNDS_MAX_TEXT)

/// Returns the cyborg's context section for the board: the need it holds, then the top open needs that fit its model. Empty when there are none.
/datum/ai_api_brain/cyborg/proc/get_needs_section()
	if(is_default_model())
		return ""
	var/datum/ai_api_needs_board/board = SSai_api.get_needs_board()
	var/list/lines = list()
	var/datum/ai_api_need/held = board.get_claimed_by(src)
	if(held)
		lines += "You hold need [describe_need(held)]."
	for(var/datum/ai_api_need/need as anything in board.get_open_needs(get_model_name(), get_turf(pawn), AI_API_NEEDS_CONTEXT_LISTED, src))
		lines += "Open need: [describe_need(need)]."
	if(!length(lines))
		return ""
	return "[lines.Join("\n")]\nTake an open need with cyborg_take_need."

/// Claims a station need and walks to it.
/datum/ai_api_tool/borg_action/take_need
	name = "cyborg_take_need"
	description = "Take an open station need by id (like N3, from your context or an offer): claims it and walks to it. Then do the work."

/datum/ai_api_tool/borg_action/take_need/build_input_schema()
	return make_schema(list("need_id" = text_property("Need id such as N3.", AI_API_HANDLE_MAX_TEXT_LENGTH)), list("need_id"))

/datum/ai_api_tool/borg_action/take_need/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/datum/ai_api_needs_board/board = SSai_api.get_needs_board()
	var/datum/ai_api_need/need = board.get_need(get_text_arg(input, "need_id", AI_API_HANDLE_MAX_TEXT_LENGTH))
	if(!need)
		return error("No such need. Use an id from your context or an offer, like N3. Usage: cyborg_take_need with need_id.")
	var/datum/ai_api_brain/cyborg/borg_brain = brain
	var/datum/ai_api_tool_result/refusal = get_order_only_refusal(need)
	if(refusal)
		return refusal
	if(!need.fits_model(borg_brain.get_model_name()))
		return error("[need.id] needs a [english_list(need.models, and_text = " or ")] cyborg, and you are a [borg_brain.get_model_name()]. Take a need from your context instead.")
	var/atom/target = need.get_target()
	if(!target && need.kind == AI_API_NEED_REQUEST && !need.target_ref)
		return take_request_without_place(board, need, borg_brain)
	if(!target)
		board.remove_need(need)
		return error("[need.id] is already gone, so there is nothing to do. Take another need from your context.")
	if(!need.is_breach_still_open())
		board.remove_need(need)
		return error("[need.id] is already sealed or holds air again, so there is nothing to do. Take another need from your context.")
	if(!board.claim(need, brain))
		return error("[need.id] was already taken by another unit. Take another need from your context.")
	var/turf/target_turf = get_turf(target)
	var/datum/ai_api_tool/borg_action/move_to/mover = new
	var/datum/ai_api_tool_result/walk = mover.execute(brain, list("destination" = "[target_turf.x],[target_turf.y]"))
	qdel(mover)
	if(walk.is_error)
		board.release(need)
		return error("You cannot reach [need.id] now: [walk.text]")
	return success("Took [borg_brain.describe_need(need)]. Target [handle_tag(borg, target)]. [walk.text] [get_kind_hint(need)][get_job_note(borg_brain.open_request_job(need))]")

/// Returns an error result if only the AI may order the need, or null if a cyborg may take it.
/datum/ai_api_tool/borg_action/take_need/proc/get_order_only_refusal(datum/ai_api_need/need)
	if(!need.ai_order_only)
		return null
	return error("[need.id] [AI_API_NEEDS_ORDER_ONLY_TEXT]")

/// Takes a request whose place is unknown: there is nowhere to walk, so the cyborg must ask the person where they are.
/datum/ai_api_tool/borg_action/take_need/proc/take_request_without_place(datum/ai_api_needs_board/board, datum/ai_api_need/need, datum/ai_api_brain/cyborg/borg_brain)
	if(!board.claim(need, borg_brain))
		return error("[need.id] was already taken by another unit. Take another need from your context.")
	return success("Took [borg_brain.describe_need(need)]. Nobody knows where they are: ask them on the radio, then go. [get_kind_hint(need)][get_job_note(borg_brain.open_request_job(need))]")

/// Returns a sentence about the job opened for a request, or nothing.
/datum/ai_api_tool/borg_action/take_need/proc/get_job_note(datum/ai_api_job/job)
	return job ? " Job [job.get_tag()] tracks it." : ""

/// Returns what to do on arrival for the need.
/datum/ai_api_tool/borg_action/take_need/proc/get_kind_hint(datum/ai_api_need/need)
	if(need.breach_place)
		return "The hole is the open space at [ai_api_turf_coordinates(need.get_breach_turf())], beside the floor you walk to. Patch it with your items (cyborg_use_tool_on). If you cannot find it, call cyborg_drop_need with not_found true."
	switch(need.kind)
		if(AI_API_NEED_MEDICAL)
			return "On arrival treat them with your items (cyborg_use_tool_on)."
		if(AI_API_NEED_ENGINEERING)
			return "On arrival fix it with your items (cyborg_use_tool_on)."
		if(AI_API_NEED_JANITOR)
			return "On arrival clean it with your items (cyborg_use_tool_on)."
		if(AI_API_NEED_HAULING)
			return "On arrival drag them to Medbay with cyborg_drag_to."
	return "On arrival do what the need says."
