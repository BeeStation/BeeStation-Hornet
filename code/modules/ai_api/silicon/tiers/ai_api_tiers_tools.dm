// Which tools each mind has. The AI's one tool list is filtered per mind, not duplicated: the front desk has the routine tools,
// the planner has every tool except speech in game. A call to something only the planner may do is refused with a text that says how to ask for it.

/// Returns the typepaths of the tools only the planner has: watches, rounds, reflexes, malfunction tools (the factory included), turrets and the shuttle.
/proc/ai_api_tiers_planner_only_tool_types()
	var/static/list/planner_only_types = list(
		/datum/ai_api_tool/watch,
		/datum/ai_api_tool/rounds,
		/datum/ai_api_tool/reflexes,
		/datum/ai_api_tool/awareness/control/turret_control,
		/datum/ai_api_tool/awareness/control/call_shuttle,
		/datum/ai_api_tool/awareness/control/set_trap,
		/datum/ai_api_tool/awareness/control/cancel_shuttle,
	)
	return planner_only_types + subtypesof(/datum/ai_api_tool/malf)

/// Returns the typepaths of the tools only the planner has to talk to the crew or the silicons in game: it never speaks, so it has none of these.
/proc/ai_api_tiers_planner_speech_tool_types()
	var/static/list/speech_types = list(
		/datum/ai_api_tool/silicon_speech/say_radio,
		/datum/ai_api_tool/silicon_speech/say_holopad,
		/datum/ai_api_tool/silicon_speech/announce,
		/datum/ai_api_tool/silicon_speech/state_laws,
		/datum/ai_api_tool/silicon_speech/say_deadchat,
		/datum/ai_api_tool/silicon_speech/pda_send,
		/datum/ai_api_tool/set_law_guide,
	)
	return speech_types

/// Returns the tools the planner has to talk to its linked cyborgs, which are not speech in game. Add the typepath of planner_to_cyborgs here.
/proc/ai_api_tiers_planner_extra_tool_types()
	var/static/list/extra_types = list(
		/datum/ai_api_tool/tiers/tell_front_desk,
		/datum/ai_api_tool/planner_to_cyborgs,
		/datum/ai_api_tool/set_duties,
		/datum/ai_api_tool/check_agents,
	)
	return extra_types

/// Returns the tool types a mind has out of all of them: the planner gets every tool but the speech ones, the front desk the routine ones. A solo AI gets all.
/datum/ai_api_brain/ai/proc/filter_tool_types_for_mind(list/tool_types)
	if(tier_role == AI_API_TIER_SOLO)
		return tool_types
	if(tier_role == AI_API_TIER_PLANNER)
		return (tool_types - ai_api_tiers_planner_speech_tool_types()) + ai_api_tiers_planner_extra_tool_types()
	var/list/planner_only = ai_api_tiers_planner_only_tool_types()
	var/list/kept = list()
	for(var/tool_type in tool_types)
		if(!(tool_type in planner_only))
			kept += tool_type
	kept += /datum/ai_api_tool/tiers/tell_planner
	return kept

/**
 * Returns TRUE if a call of a tool the front desk has is something only the planner may do: shocking a door,
 * failing a job, and switching an air alarm to siphon, flood or panic.
 */
/proc/ai_api_tiers_is_planner_call(tool_name, list/input)
	if(!islist(input))
		return FALSE
	switch(tool_name)
		if("door_control")
			return input["action"] in list(AI_API_DOOR_ELECTRIFY, AI_API_DOOR_SHOCK_TIMED)
		if("job")
			return input["action"] in list(AI_API_JOB_ACTION_FAIL)
		if("assign_job")
			return !isnull(input["mission"])
		if("air_alarm")
			return ai_api_tiers_is_harmful_air_alarm_call(input)
	return FALSE

/// Returns TRUE if an air_alarm call siphons the air out of a room, or sets a flood or panic mode.
/proc/ai_api_tiers_is_harmful_air_alarm_call(list/input)
	var/list/scrubbers = input["scrubbers"]
	var/list/vents = input["vents"]
	if(islist(scrubbers) && scrubbers["mode"] == "siphon")
		return TRUE
	if(islist(vents) && vents["direction"] == "siphon")
		return TRUE
	var/alarm_mode = input["alarm_mode"]
	return istext(alarm_mode) && (findtext(alarm_mode, "flood") || findtext(alarm_mode, "siphon") || findtext(alarm_mode, "panic"))

/// Returns the refusal text for a call the front desk may not make, or null. Only the front desk is refused.
/datum/ai_api_brain/ai/proc/get_tier_refusal(tool_name, list/input)
	if(tier_role != AI_API_TIER_FRONT_DESK || !istext(tool_name))
		return null
	if(!tools_by_name[tool_name])
		return planner?.tools_by_name[tool_name] ? AI_API_TIERS_PLANNER_ONLY_TEXT : null
	if(ai_api_tiers_is_planner_call(tool_name, input))
		return AI_API_TIERS_PLANNER_ONLY_TEXT
	return null

/// Refuses what the front desk may not do, runs the tool, and then notes what it did to the eye and to the other mind.
/datum/ai_api_brain/ai/run_tool(list/block)
	if(tier_role == AI_API_TIER_SOLO)
		return ..()
	var/refusal = get_tier_refusal(block["name"], block["input"])
	if(refusal)
		SSai_api.log_activity(source_name, AI_API_ACTIVITY_TOOL_CALL, "[block["name"]] refused: planner only")
		return new /datum/ai_api_tool_result(refusal, TRUE)
	var/datum/ai_api_eye_snapshot/snapshot = new(pawn)
	. = ..()
	note_tool_effects(block, ., snapshot)
