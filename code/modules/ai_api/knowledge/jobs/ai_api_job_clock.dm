// The round clock: how long the round has run, how long it is expected to run and where the shuttle is.

/// Returns how long the round has run, in ticks of world.time.
/proc/ai_api_get_round_time()
	return max(0, world.time - SSticker.round_start_time)

/// Returns ticks of world.time as "h:mm", for example "1:05".
/proc/ai_api_format_round_time(ticks)
	var/total_minutes = round(ticks / (1 MINUTES))
	return "[round(total_minutes / 60)]:[add_leading(num2text(total_minutes % 60), 2, "0")]"

/// Returns TRUE while the emergency shuttle is on its way, docked or leaving.
/proc/ai_api_shuttle_is_called()
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	if(!shuttle)
		return FALSE
	return shuttle.mode == SHUTTLE_CALL || shuttle.mode == SHUTTLE_DOCKED || shuttle.mode == SHUTTLE_IGNITING || shuttle.mode == SHUTTLE_ESCAPE

/// Returns the shuttle's state for the clock line.
/proc/ai_api_get_shuttle_clock_text()
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	if(!ai_api_shuttle_is_called())
		return "Shuttle: not called."
	switch(shuttle.mode)
		if(SHUTTLE_CALL)
			return "Shuttle called: docks in [shuttle.getTimerStr()]."
		if(SHUTTLE_ESCAPE)
			return "Shuttle has left the station."
	return "Shuttle docked: leaves in [shuttle.getTimerStr()]."

/// Returns the clock line: "Round 0:42 of ~2:00. Shuttle: not called."
/proc/ai_api_get_round_clock_text()
	return "Round [ai_api_format_round_time(ai_api_get_round_time())] of ~[ai_api_format_round_time(AI_API_ROUND_EXPECTED_LENGTH)]. [ai_api_get_shuttle_clock_text()]"

/// Returns the clock line for the context block. Add it to get_context_sections().
/datum/ai_api_brain/silicon/proc/get_round_clock_section()
	return ai_api_get_round_clock_text()
