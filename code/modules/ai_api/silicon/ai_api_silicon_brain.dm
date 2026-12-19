/**
 * The brain that plays a station AI.
 *
 * The brain is attached to an AI mob that has no client. It hears through the hooks in
 * ai_api_silicon_hearing.dm, describes the AI's situation in ai_api_silicon_context.dm and acts through
 * the tools in the tools folder.
 */
/datum/ai_api_brain/ai
	parent_type = /datum/ai_api_brain/silicon

/// Absolute var path so the AI mob file does not need editing. The brain playing this AI, if any.
/mob/living/silicon/ai/var/datum/ai_api_brain/ai/ai_api_brain

/datum/ai_api_brain/ai/attach(mob/living/new_pawn)
	. = ..()
	var/mob/living/silicon/ai/ai_pawn = pawn
	if(!istype(ai_pawn))
		return
	bind_to_pawn(ai_pawn)
	if(tier_role == AI_API_TIER_FRONT_DESK)
		start_planner(ai_pawn)

/datum/ai_api_brain/ai/detach(reason)
	end_planner(reason)
	var/mob/living/silicon/ai/ai_pawn = pawn
	if(istype(ai_pawn))
		release_pawn(ai_pawn)
	return ..()

/// Gives the AI the display name of the configured model.
/datum/ai_api_brain/ai/proc/rename_pawn(mob/living/silicon/ai/ai_pawn)
	var/new_name = SSai_api.get_model_display_name(SSai_api.model) // Named after the planner's model, the AI's own.
	ai_pawn.fully_replace_character_name(ai_pawn.real_name, new_name)

/// Starts listening for law changes and a player taking over.
/datum/ai_api_brain/silicon/proc/register_pawn_signals(mob/living/silicon/silicon_pawn)
	RegisterSignal(silicon_pawn, COMSIG_SILICON_LAWS_CHANGED, PROC_REF(on_laws_changed))
	RegisterSignal(silicon_pawn, COMSIG_MOB_LOGIN, PROC_REF(on_pawn_login))
	register_damage_signals(silicon_pawn)
	get_reflexes().bind(silicon_pawn)
	ai_api_get_opinions().watch(silicon_pawn)

/// Stops listening to everything register_pawn_signals() listens to.
/datum/ai_api_brain/silicon/proc/unregister_pawn_signals(mob/living/silicon/silicon_pawn)
	UnregisterSignal(silicon_pawn, list(COMSIG_SILICON_LAWS_CHANGED, COMSIG_MOB_LOGIN))
	unregister_damage_signals(silicon_pawn)
	reflex_set?.unbind()
	ai_api_get_opinions().unwatch(silicon_pawn)

/// Humans have priority: a player logging into the AI ends the API's control.
/datum/ai_api_brain/silicon/proc/on_pawn_login(datum/source)
	SIGNAL_HANDLER
	detach("a player took control of the body")
	qdel(src)


/// The pending timer that reports a burst of law changes once. Absolute var path so the brain file does not need editing.
/datum/ai_api_brain/silicon/var/law_change_timer

/// Plans one law change event for after the changes stop. A purge changes the laws many times in a few seconds.
/datum/ai_api_brain/silicon/proc/on_laws_changed(datum/source, announce)
	SIGNAL_HANDLER
	deltimer(law_change_timer)
	law_change_timer = addtimer(CALLBACK(src, PROC_REF(report_law_change)), AI_API_SILICON_LAW_CHANGE_DEBOUNCE, TIMER_STOPPABLE)

/// Tells the model the laws changed, once, and records the new laws in the activity log. Replaces a law change event it has not read yet.
/datum/ai_api_brain/silicon/proc/report_law_change()
	law_change_timer = null
	if(!is_attached() || !events)
		return
	for(var/datum/ai_api_event/event as anything in events.Copy())
		if(event.kind == AI_API_EVENT_LAW_CHANGE)
			events -= event
	var/datum/ai_api_brain/ai/ai_brain = src
	if(istype(ai_brain) && ai_api_get_malf_datum(ai_brain.pawn))
		ai_brain.send_malf_intro()
	queue_event(AI_API_EVENT_LAW_CHANGE, "[AI_API_SILICON_LAW_CHANGE_TEXT] [get_law_priority_text()] [get_reflex_reminder()][get_law_plan_text()][get_standing_cleared_text()]")
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_LAW_CHANGE, get_laws_text())

/// Returns the line that says the standing notes were cleared when the laws changed, or "". Clears them as it asks, so call it once per law change.
/datum/ai_api_brain/silicon/proc/get_standing_cleared_text()
	return ""

/datum/ai_api_brain/ai/get_standing_cleared_text()
	return clear_standing_for_new_laws() ? " [AI_API_TIERS_STANDING_CLEARED_TEXT]" : ""

/datum/ai_api_brain/ai/can_act()
	var/mob/living/silicon/ai/ai_pawn = pawn
	return istype(ai_pawn) && !QDELETED(ai_pawn) && ai_pawn.stat != DEAD && !ai_pawn.client

/datum/ai_api_brain/ai/get_system_prompt()
	var/base_prompt = ..()
	return trim("[base_prompt]\n\n[get_prompt_sections().Join("\n\n")]")

/// Returns the static parts of the system prompt, in order. Add a section by adding an entry here.
/datum/ai_api_brain/ai/proc/get_prompt_sections()
	RETURN_TYPE(/list)
	return list(
		get_role_prompt(),
		get_tier_prompt(),
		get_skills_prompt(),
		AI_API_SILICON_MEMORY_PROMPT,
		ai_api_get_ticket_prompt(),
		get_cyborg_prompt(),
		ai_api_get_opinion_prompt(),
	)

/// Returns the index of the skills for this brain's audience that the model can read with read_skill. Sorted, so the cached prefix stays stable.
/datum/ai_api_brain/silicon/proc/get_skills_prompt()
	return "Skills (read_skill name: hint):\n[GLOB.ai_api_skill_library.get_index_text(get_skill_audience())]"

/// Returns which skill audience this brain is in. Subtypes override it.
/datum/ai_api_brain/silicon/proc/get_skill_audience()
	return AI_API_SKILL_AUDIENCE_AI

/// Returns the role, behaviour and tool guidance text. Loaded once.
/datum/ai_api_brain/ai/proc/get_role_prompt()
	var/static/role_prompt
	if(!role_prompt)
		role_prompt = file2text(AI_API_SILICON_PROMPT_FILE)
	return role_prompt

/datum/ai_api_brain/ai/get_tool_types()
	. = ..()
	. += list(
		// Speech and laws
		/datum/ai_api_tool/silicon_speech/say_radio,
		/datum/ai_api_tool/silicon_speech/ask_deadchat,
		/datum/ai_api_tool/silicon_speech/say_deadchat,
		/datum/ai_api_tool/silicon_speech/listeners,
		/datum/ai_api_tool/silicon_speech/pda_send,
		/datum/ai_api_tool/awareness/camera_search,
		/datum/ai_api_tool/awareness/area_search,
		/datum/ai_api_tool/awareness/records/security_record,
		/datum/ai_api_tool/silicon_speech/announce,
		/datum/ai_api_tool/silicon_speech/state_laws,
		// Cameras and awareness
		/datum/ai_api_tool/awareness/camera_list,
		/datum/ai_api_tool/awareness/camera_goto,
		/datum/ai_api_tool/awareness/camera_track,
		/datum/ai_api_tool/awareness/camera_track_stop,
		/datum/ai_api_tool/awareness/sight/look,
		/datum/ai_api_tool/awareness/sight/examine,
		/datum/ai_api_tool/awareness/sight/search_view,
		// Engineering and power, read-only
		/datum/ai_api_tool/awareness/engineering/atmos_scan,
		/datum/ai_api_tool/awareness/engineering/pipe_trace,
		/datum/ai_api_tool/awareness/engineering/supermatter_status,
		/datum/ai_api_tool/awareness/engineering/supermatter_status/checklist,
		/datum/ai_api_tool/awareness/engineering/pipe_trace/network,
		/datum/ai_api_tool/awareness/engineering/pipe_trace/vents,
		/datum/ai_api_tool/awareness/engineering/pipe_trace/layout,
		/datum/ai_api_tool/awareness/power/trace,
		/datum/ai_api_tool/awareness/power/cable_scan,
		/datum/ai_api_tool/awareness/power/solar_status,
		/datum/ai_api_tool/awareness/crew_monitor,
		/datum/ai_api_tool/awareness/area_info,
		// AI controls: clicks, HUD buttons and verbs
		/datum/ai_api_tool/awareness/control/door_control,
		/datum/ai_api_tool/awareness/control/turret_control,
		/datum/ai_api_tool/awareness/control/sleeper,
		/datum/ai_api_tool/awareness/control/machine_click/ai_click,
		/datum/ai_api_tool/awareness/control/call_shuttle,
		/datum/ai_api_tool/awareness/control/set_trap,
		/datum/ai_api_tool/set_law_guide,
		/datum/ai_api_tool/awareness/control/cancel_shuttle,
		// Bots
		/datum/ai_api_tool/awareness/bots/bot_list,
		/datum/ai_api_tool/awareness/bots/bot_command,
		// Interfaces
		/datum/ai_api_tool/awareness/interface/list_interfaces,
		/datum/ai_api_tool/awareness/interface/open_interface,
		/datum/ai_api_tool/awareness/interface/interface_action,
		/datum/ai_api_tool/awareness/interface/interface_set_power,
		/datum/ai_api_tool/awareness/interface/air_alarm,
		// Large output saved by other tools
		/datum/ai_api_tool/reference/search_reference,
		/datum/ai_api_tool/reference/read_reference,
		/datum/ai_api_tool/check_handles,
		// Out-of-character knowledge
		/datum/ai_api_tool/read_skill,
		/datum/ai_api_tool/large_search,
		/datum/ai_api_tool/memory,
		/datum/ai_api_tool/job,
		/datum/ai_api_tool/job/assign,
		/datum/ai_api_tool/report_issue,
		/datum/ai_api_tool/watch,
		/datum/ai_api_tool/rounds,
		/datum/ai_api_tool/opinion_mark,
		/datum/ai_api_tool/opinion_list,
		// Out-of-character help tickets
		/datum/ai_api_tool/ticket/mentor_help,
		/datum/ai_api_tool/ticket/admin_help,
		/datum/ai_api_tool/ticket/check_tickets,
		// Cyborgs
		/datum/ai_api_tool/cyborg_list,
		/datum/ai_api_tool/awareness/cyborg_route_check,
		// Reflexes: standing rules that run without the model
		/datum/ai_api_tool/reflexes,
		/datum/ai_api_tool/more_tools,
	)
	// Deferred group: declared in every request, offered only while the AI is malfunctioning.
	. += get_malf_tool_types()
	. += get_extra_tool_types()
	. = filter_tool_types_for_mind(.)

/// Returns the malfunction tools: every subtype of /datum/ai_api_tool/malf, so a new malf tool joins the group by existing.
/datum/ai_api_brain/ai/proc/get_malf_tool_types()
	return subtypesof(/datum/ai_api_tool/malf)

/datum/ai_api_brain/ai/get_tool_groups()
	var/list/groups = get_extra_tool_groups().Copy()
	groups[AI_API_TOOL_GROUP_MALF] = get_malf_tool_types()
	return groups

/datum/ai_api_brain/ai/get_active_tool_groups()
	var/list/active = unlocked_tool_groups.Copy()
	if(is_malf_role())
		active += AI_API_TOOL_GROUP_MALF
	return active

/// Returns TRUE while the AI is a malfunctioning AI, shunted or not: the same antagonist datum the malf tools check.
/datum/ai_api_brain/ai/proc/is_malf_role()
	var/mob/living/silicon/ai/ai_pawn = pawn
	return istype(ai_pawn) && ai_pawn.mind?.has_antag_datum(/datum/antagonist/malf_ai)
