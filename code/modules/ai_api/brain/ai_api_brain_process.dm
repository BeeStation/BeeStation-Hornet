// Overrides /datum/proc/process so SSai_api can call it. Deciding when a brain may send a request, and starting turns.

/// Called by SSai_api every fire. Starts a compaction or a turn if everything allows it.
/datum/ai_api_brain/process(delta_time)
	if(!can_start_request())
		return
	if(needs_compaction())
		start_compaction()
		return
	if(length(events))
		start_turn()

/// Returns TRUE if no rule stops a new request right now.
/datum/ai_api_brain/proc/can_start_request()
	if(!is_attached() || !can_act() || !SSai_api.is_active())
		return FALSE
	if(pending_request || in_turn)
		return FALSE
	if(paused && !try_resume())
		return FALSE
	return (REALTIMEOFDAY - last_request_time) >= SSai_api.poll_interval

/// Appends the queued events as one user message and sends it.
/datum/ai_api_brain/proc/start_turn()
	if(IsAdminAdvancedProcCall())
		return
	history += list(build_event_message())
	in_turn = TRUE
	tool_iterations = 0
	send_turn_request()
