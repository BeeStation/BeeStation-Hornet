/**
 * The brain that plays a cyborg.
 *
 * A cyborg is a subagent of the AI: it runs on the cheaper cyborg model, takes orders from its connected AI over
 * AI Private and asks that AI questions there. It hears through ai_api_cyborg_hearing.dm, describes itself in
 * ai_api_cyborg_context.dm and acts through its tools.
 */
/datum/ai_api_brain/cyborg
	parent_type = /datum/ai_api_brain/silicon
	source_name = "Cyborg"

/// Absolute var path so the robot file does not need editing. The brain playing this cyborg, if any.
/mob/living/silicon/robot/var/datum/ai_api_brain/cyborg/ai_api_brain

/datum/ai_api_brain/cyborg/attach(mob/living/new_pawn)
	. = ..()
	var/mob/living/silicon/robot/robot_pawn = pawn
	if(!istype(robot_pawn))
		return
	robot_pawn.ai_api_brain = src
	source_name = robot_pawn.real_name
	register_pawn_signals(robot_pawn)
	ensure_ai_private_channel(robot_pawn)
	ai_api_attach_cyborg_controller(robot_pawn)

/datum/ai_api_brain/cyborg/detach(reason)
	var/mob/living/silicon/robot/robot_pawn = pawn
	if(istype(robot_pawn))
		unregister_pawn_signals(robot_pawn)
		ai_api_detach_cyborg_controller(robot_pawn)
		robot_pawn.ai_api_release_interface()
		robot_pawn.ai_api_brain = null
	return ..()

/// Cyborgs run on their own, cheaper model.
/datum/ai_api_brain/cyborg/get_model()
	return SSai_api.cyborg_model

/// A cyborg acts while it is alive, unlocked, has power and nobody plays it.
/datum/ai_api_brain/cyborg/can_act()
	var/mob/living/silicon/robot/robot_pawn = pawn
	if(!istype(robot_pawn) || QDELETED(robot_pawn))
		return FALSE
	if(robot_pawn.stat == DEAD || robot_pawn.client || robot_pawn.lockcharge)
		return FALSE
	return robot_pawn.cell && robot_pawn.cell.charge > 0

/**
 * Gives the cyborg's radio the AI Private channel, as an AI shell gets its AI's channels.
 *
 * Cyborgs have no encryption key for it by default, and without it neither side of the conversation could be heard.
 */
/datum/ai_api_brain/cyborg/proc/ensure_ai_private_channel(mob/living/silicon/robot/robot_pawn)
	var/obj/item/radio/borg_radio = robot_pawn.radio
	if(!borg_radio)
		return
	LAZYINITLIST(borg_radio.channels)
	if(borg_radio.channels[RADIO_CHANNEL_AI_PRIVATE])
		return
	borg_radio.channels[RADIO_CHANNEL_AI_PRIVATE] = TRUE
	borg_radio.secure_radio_connections[RADIO_CHANNEL_AI_PRIVATE] = add_radio(borg_radio, GLOB.radiochannels[RADIO_CHANNEL_AI_PRIVATE])
	borg_radio.subspace_transmission = TRUE

/datum/ai_api_brain/cyborg/get_system_prompt()
	var/base_prompt = ..()
	return trim("[base_prompt]\n\n[get_prompt_sections().Join("\n\n")]")

/// Returns the static parts of the system prompt, in order. Add a section by adding an entry here.
/datum/ai_api_brain/cyborg/proc/get_prompt_sections()
	return list(
		get_role_prompt(),
		get_skills_prompt(),
	)

/datum/ai_api_brain/cyborg/get_skill_audience()
	return AI_API_SKILL_AUDIENCE_CYBORG

/// Returns the role, behaviour and tool guidance text. Loaded once.
/datum/ai_api_brain/cyborg/proc/get_role_prompt()
	var/static/role_prompt
	if(!role_prompt)
		role_prompt = file2text(AI_API_CYBORG_PROMPT_FILE)
	return role_prompt

/datum/ai_api_brain/cyborg/get_tool_types()
	. = ..()
	. += list(
		// Speech and laws
		/datum/ai_api_tool/silicon_speech/say_radio,
		/datum/ai_api_tool/silicon_speech/say_aloud,
		/datum/ai_api_tool/silicon_speech/state_laws,
		// Movement and module tools, carried out over time by the behaviour controller
		/datum/ai_api_tool/borg_action/status,
		/datum/ai_api_tool/borg_action/select_tool,
		/datum/ai_api_tool/borg_action/move_to,
		/datum/ai_api_tool/borg_action/follow,
		/datum/ai_api_tool/borg_action/stop,
		/datum/ai_api_tool/borg_action/use_tool_on,
		/datum/ai_api_tool/borg_action/engage,
		/datum/ai_api_tool/borg_action/fire_at,
		/datum/ai_api_tool/borg_action/use_on_all,
		/datum/ai_api_tool/borg_action/pull,
		/datum/ai_api_tool/borg_action/stop_pulling,
		/datum/ai_api_tool/borg_action/flee,
		/datum/ai_api_tool/borg_action/recharge,
		/datum/ai_api_tool/borg_action/leave_station,
		/datum/ai_api_tool/borg_action/use_tool_self,
		/datum/ai_api_tool/borg_action/toggle_headlamp,
		/datum/ai_api_tool/borg_action/wait,
		// Module item options (hypospray reagent, RCD mode, gun mode)
		/datum/ai_api_tool/borg_action/item_option/list_options,
		/datum/ai_api_tool/borg_action/item_option/set_option,
		/datum/ai_api_tool/borg_action/choose_model,
		/datum/ai_api_tool/borg_action/surgery/list_available,
		/datum/ai_api_tool/borg_action/surgery/start,
		/datum/ai_api_tool/borg_action/deconstruct,
		/datum/ai_api_tool/borg_action/route,
		/datum/ai_api_tool/borg_action/list_areas,
		/datum/ai_api_tool/borg_action/drag_to,
		/datum/ai_api_tool/borg_action/carry,
		/datum/ai_api_tool/borg_action/drop_rider,
		/datum/ai_api_tool/borg_action/spin,
		/datum/ai_api_tool/borg_action/wires,
		/datum/ai_api_tool/awareness/control/machine_click/cyborg_click,
		// Engineering and power, read-only
		/datum/ai_api_tool/awareness/engineering/atmos_scan/cyborg,
		/datum/ai_api_tool/awareness/engineering/pipe_trace/cyborg,
		/datum/ai_api_tool/awareness/engineering/pipe_trace/vents/cyborg,
		/datum/ai_api_tool/awareness/engineering/supermatter_status/cyborg,
		/datum/ai_api_tool/awareness/engineering/supermatter_status/checklist/cyborg,
		/datum/ai_api_tool/awareness/power/trace/cyborg,
		/datum/ai_api_tool/awareness/power/cable_scan/cyborg,
		/datum/ai_api_tool/awareness/power/solar_status/cyborg,
		// Sight
		/datum/ai_api_tool/awareness/sight/look/cyborg,
		/datum/ai_api_tool/awareness/sight/search_view/cyborg,
		/datum/ai_api_tool/awareness/sight/examine/cyborg,
		// Doors and machine interfaces
		/datum/ai_api_tool/awareness/control/door_control/cyborg,
		/datum/ai_api_tool/awareness/control/firelock_control/cyborg,
		/datum/ai_api_tool/awareness/interface/list_interfaces/cyborg,
		/datum/ai_api_tool/awareness/interface/open_interface/cyborg,
		/datum/ai_api_tool/awareness/interface/interface_action/cyborg,
		/datum/ai_api_tool/check_handles,
		// Out-of-character knowledge
		/datum/ai_api_tool/read_skill,
		/datum/ai_api_tool/task_list,
	)
