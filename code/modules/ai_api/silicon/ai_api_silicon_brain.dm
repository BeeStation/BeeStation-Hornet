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
	ai_pawn.ai_api_brain = src
	rename_pawn(ai_pawn)
	source_name = ai_pawn.real_name
	register_pawn_signals(ai_pawn)
	register_crew_watch()

/datum/ai_api_brain/ai/detach(reason)
	var/mob/living/silicon/ai/ai_pawn = pawn
	if(istype(ai_pawn))
		unregister_pawn_signals(ai_pawn)
		unregister_crew_watch()
		clear_intercom_taps() // Puts tapped intercoms back as they were.
		REMOVE_TRAIT(ai_pawn, TRAIT_PRESERVE_UI_WITHOUT_CLIENT, AI_API_UI_TRAIT_SOURCE)
		ai_pawn.ai_api_brain = null
	return ..()

/// Gives the AI the display name of the configured model.
/datum/ai_api_brain/ai/proc/rename_pawn(mob/living/silicon/ai/ai_pawn)
	var/new_name = SSai_api.get_model_display_name(get_model())
	ai_pawn.fully_replace_character_name(ai_pawn.real_name, new_name)

/// Starts listening for law changes and a player taking over.
/datum/ai_api_brain/silicon/proc/register_pawn_signals(mob/living/silicon/silicon_pawn)
	RegisterSignal(silicon_pawn, COMSIG_SILICON_LAWS_CHANGED, PROC_REF(on_laws_changed))
	RegisterSignal(silicon_pawn, COMSIG_MOB_LOGIN, PROC_REF(on_pawn_login))
	register_damage_signals(silicon_pawn)
	ai_api_get_opinions().watch(silicon_pawn)

/// Stops listening to everything register_pawn_signals() listens to.
/datum/ai_api_brain/silicon/proc/unregister_pawn_signals(mob/living/silicon/silicon_pawn)
	UnregisterSignal(silicon_pawn, list(COMSIG_SILICON_LAWS_CHANGED, COMSIG_MOB_LOGIN))
	unregister_damage_signals(silicon_pawn)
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
	queue_event(AI_API_EVENT_LAW_CHANGE, AI_API_SILICON_LAW_CHANGE_TEXT)
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_LAW_CHANGE, get_laws_text())

/datum/ai_api_brain/ai/can_act()
	var/mob/living/silicon/ai/ai_pawn = pawn
	return istype(ai_pawn) && !QDELETED(ai_pawn) && ai_pawn.stat != DEAD && !ai_pawn.client

/datum/ai_api_brain/ai/get_system_prompt()
	var/base_prompt = ..()
	return trim("[base_prompt]\n\n[get_prompt_sections().Join("\n\n")]")

/// Returns the static parts of the system prompt, in order. Add a section by adding an entry here.
/datum/ai_api_brain/ai/proc/get_prompt_sections()
	return list(
		get_role_prompt(),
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
		/datum/ai_api_tool/silicon_speech/say_holopad,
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
		/datum/ai_api_tool/awareness/crew_manifest,
		/datum/ai_api_tool/awareness/records/crew_record,
		/datum/ai_api_tool/awareness/records/find_records,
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
		/datum/ai_api_tool/awareness/station_status,
		/datum/ai_api_tool/awareness/area_info,
		// AI controls: clicks, HUD buttons and verbs
		/datum/ai_api_tool/awareness/control/door_control,
		/datum/ai_api_tool/awareness/control/firelock_control,
		/datum/ai_api_tool/awareness/control/listen_intercom,
		/datum/ai_api_tool/awareness/control/list_listening,
		/datum/ai_api_tool/awareness/control/machine_click/ai_click,
		/datum/ai_api_tool/awareness/control/holopad_project,
		/datum/ai_api_tool/awareness/control/holopad_end,
		/datum/ai_api_tool/awareness/control/call_shuttle,
		/datum/ai_api_tool/awareness/control/cancel_shuttle,
		/datum/ai_api_tool/awareness/control/view_core,
		/datum/ai_api_tool/awareness/control/toggle_camera_light,
		/datum/ai_api_tool/awareness/control/set_sensor_hud,
		/datum/ai_api_tool/awareness/control/toggle_anchor,
		/datum/ai_api_tool/awareness/control/take_photo,
		/datum/ai_api_tool/awareness/control/list_photos,
		/datum/ai_api_tool/awareness/control/set_hologram_appearance,
		/datum/ai_api_tool/awareness/control/set_core_display,
		/datum/ai_api_tool/awareness/control/radio_settings,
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
		// Malfunction (always present so the tool list, and the cache, never change)
		/datum/ai_api_tool/malf/status,
		/datum/ai_api_tool/malf/list_modules,
		/datum/ai_api_tool/malf/buy_module,
		/datum/ai_api_tool/malf/use_ability,
		/datum/ai_api_tool/malf/hack_apc,
		/datum/ai_api_tool/check_handles,
		// Out-of-character knowledge
		/datum/ai_api_tool/list_skills,
		/datum/ai_api_tool/read_skill,
		/datum/ai_api_tool/game_reference/search_game_data,
		/datum/ai_api_tool/game_reference/get_game_data,
		/datum/ai_api_tool/game_reference/list_subtypes,
		/datum/ai_api_tool/memory,
		/datum/ai_api_tool/task_list,
		/datum/ai_api_tool/report_issue,
		/datum/ai_api_tool/person_opinion,
		// Out-of-character help tickets
		/datum/ai_api_tool/ticket/mentor_help,
		/datum/ai_api_tool/ticket/admin_help,
		/datum/ai_api_tool/ticket/check_tickets,
		// Cyborgs
		/datum/ai_api_tool/cyborg_list,
		/datum/ai_api_tool/awareness/cyborg_route_check,
	)
