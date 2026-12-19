/**
 * The brain that plays a cyborg.
 *
 * A cyborg is a subagent of the AI: it runs on the cheaper cyborg model, takes orders from its connected AI over
 * binary and asks that AI questions there. It hears through ai_api_cyborg_hearing.dm, describes itself in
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
	attached_time = world.time
	register_pawn_signals(robot_pawn)
	ai_api_ensure_messenger(robot_pawn)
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

/datum/ai_api_brain/cyborg/get_system_prompt()
	var/base_prompt = ..()
	return trim("[base_prompt]\n\n[get_prompt_sections().Join("\n\n")]")

/// Returns the static parts of the system prompt, in order. Add a section by adding an entry here.
/datum/ai_api_brain/cyborg/proc/get_prompt_sections()
	RETURN_TYPE(/list)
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
	. += get_always_tool_types()
	. += get_self_planning_tool_types()
	. += get_work_tool_types()
	. += get_model_tool_groups_types()

/// Returns the tools every cyborg has from the start: speech, getting about and asking for help. A Default cyborg has only these and cyborg_choose_model.
/datum/ai_api_brain/cyborg/proc/get_always_tool_types()
	return list(
		// Speech and laws
		/datum/ai_api_tool/silicon_speech/say_radio,
		/datum/ai_api_tool/silicon_speech/ask_deadchat,
		/datum/ai_api_tool/silicon_speech/say_deadchat,
		/datum/ai_api_tool/silicon_speech/pda_send,
		/datum/ai_api_tool/silicon_speech/say_aloud,
		/datum/ai_api_tool/silicon_speech/state_laws,
		// Movement, carried out over time by the behaviour controller
		/datum/ai_api_tool/borg_action/status,
		/datum/ai_api_tool/borg_action/select_tool,
		/datum/ai_api_tool/borg_action/move_to,
		/datum/ai_api_tool/borg_action/follow,
		/datum/ai_api_tool/borg_action/stop,
		/datum/ai_api_tool/borg_action/flee,
		/datum/ai_api_tool/borg_action/recharge,
		/datum/ai_api_tool/borg_action/wait,
		/datum/ai_api_tool/borg_action/route,
		/datum/ai_api_tool/borg_action/list_areas,
		/datum/ai_api_tool/borg_action/list_transit,
		// Sight and doors
		/datum/ai_api_tool/awareness/sight/look/cyborg,
		/datum/ai_api_tool/awareness/sight/search_view/cyborg,
		/datum/ai_api_tool/awareness/area_search/cyborg,
		/datum/ai_api_tool/awareness/sight/examine/cyborg,
		/datum/ai_api_tool/awareness/control/door_control/cyborg,
		/datum/ai_api_tool/check_handles,
		// Out-of-character knowledge
		/datum/ai_api_tool/read_skill,
		/datum/ai_api_tool/large_search/cyborg,
		/datum/ai_api_tool/job,
		/datum/ai_api_tool/ask_ai,
		/datum/ai_api_tool/set_law_guide,
		/datum/ai_api_tool/borg_action/rename,
		/datum/ai_api_tool/borg_action/resist,
		/datum/ai_api_tool/borg_action/mark_blocked,
		/datum/ai_api_tool/borg_action/drop_need,
		/datum/ai_api_tool/opinion_mark,
		/datum/ai_api_tool/opinion_list,
		/datum/ai_api_tool/report_issue,
		/datum/ai_api_tool/watch,
		// Reflexes: standing rules that run without the model
		/datum/ai_api_tool/reflexes,
	)

/// Returns the tools of a cyborg that is its own planner (no AI, or lawsync off): standing duties for itself. Reminders, watches and the law guide are in the always tools.
/datum/ai_api_brain/cyborg/proc/get_self_planning_tool_types()
	if(!pawn || !must_write_own_guide())
		return list()
	return list(/datum/ai_api_tool/set_duties/own)

/// Returns the tools of a cyborg that has chosen its model, whatever the model. Deferred until then.
/datum/ai_api_brain/cyborg/proc/get_work_tool_types()
	return list(
		/datum/ai_api_tool/borg_action/use_tool_on,
		/datum/ai_api_tool/borg_action/use_tool_on/use_item,
		/datum/ai_api_tool/borg_action/take_need,
		/datum/ai_api_tool/borg_action/engage,
		/datum/ai_api_tool/borg_action/fire_at,
		/datum/ai_api_tool/borg_action/use_on_all,
		/datum/ai_api_tool/borg_action/pull,
		/datum/ai_api_tool/borg_action/stop_pulling,
		/datum/ai_api_tool/borg_action/leave_station,
		/datum/ai_api_tool/borg_action/use_tool_self,
		/datum/ai_api_tool/borg_action/toggle_headlamp,
		// Module item options (hypospray reagent, RCD mode, gun mode)
		/datum/ai_api_tool/borg_action/item_option/list_options,
		/datum/ai_api_tool/borg_action/item_option/set_option,
		/datum/ai_api_tool/borg_action/drag_to,
		/datum/ai_api_tool/borg_action/carry,
		/datum/ai_api_tool/borg_action/drop_rider,
		/datum/ai_api_tool/borg_action/spin,
		/datum/ai_api_tool/awareness/control/machine_click/cyborg_click,
		// Engineering and power, read-only
		/datum/ai_api_tool/awareness/engineering/atmos_scan/cyborg,
		/datum/ai_api_tool/awareness/engineering/pipe_trace/cyborg,
		/datum/ai_api_tool/awareness/engineering/pipe_trace/vents/cyborg,
		/datum/ai_api_tool/awareness/engineering/pipe_trace/layout/cyborg,
		/datum/ai_api_tool/awareness/engineering/pipe_device,
		/datum/ai_api_tool/awareness/engineering/supermatter_status/cyborg,
		/datum/ai_api_tool/awareness/engineering/supermatter_status/checklist/cyborg,
		/datum/ai_api_tool/awareness/power/trace/cyborg,
		/datum/ai_api_tool/awareness/power/cable_scan/cyborg,
		/datum/ai_api_tool/awareness/power/solar_status/cyborg,
		// Machines
		/datum/ai_api_tool/awareness/control/turret_control,
		/datum/ai_api_tool/awareness/control/sleeper,
		/datum/ai_api_tool/awareness/control/firelock_control/cyborg,
		/datum/ai_api_tool/awareness/interface/list_interfaces/cyborg,
		/datum/ai_api_tool/awareness/interface/open_interface/cyborg,
		/datum/ai_api_tool/awareness/interface/interface_action/cyborg,
		/datum/ai_api_tool/awareness/interface/air_alarm,
		// Fighting positions
		/datum/ai_api_tool/borg_action/firing_spots,
		/datum/ai_api_tool/borg_action/choke_points,
		/datum/ai_api_tool/borg_action/keep_down,
	)

/// Returns the tools that only some models can use, in a fixed order: model choice, surgery, building, deconstruction, wires.
/datum/ai_api_brain/cyborg/proc/get_model_tool_groups_types()
	var/list/types = list()
	for(var/label in get_model_tool_groups())
		types += get_model_tool_groups()[label]
	return types

/// Returns the group labels to the tools of each deferred group. A cyborg model group is offered only when the cyborg's items fit it.
/datum/ai_api_brain/cyborg/proc/get_model_tool_groups()
	RETURN_TYPE(/list)
	var/static/list/groups = list(
		AI_API_TOOL_GROUP_MODEL_CHOICE = list(/datum/ai_api_tool/borg_action/choose_model),
		AI_API_TOOL_GROUP_SURGERY = list(/datum/ai_api_tool/borg_action/surgery/list_available, /datum/ai_api_tool/borg_action/surgery/start),
		AI_API_TOOL_GROUP_BUILD = list(/datum/ai_api_tool/borg_action/build, /datum/ai_api_tool/borg_action/rcd, /datum/ai_api_tool/borg_action/use_tool_on/rpd),
		AI_API_TOOL_GROUP_DECONSTRUCT = list(/datum/ai_api_tool/borg_action/deconstruct),
		AI_API_TOOL_GROUP_WIRES = list(/datum/ai_api_tool/borg_action/wires),
	)
	return groups

/datum/ai_api_brain/cyborg/get_tool_groups()
	var/list/groups = get_model_tool_groups().Copy()
	groups[AI_API_TOOL_GROUP_WORK] = get_work_tool_types()
	return groups

/datum/ai_api_brain/cyborg/get_active_tool_groups()
	var/mob/living/silicon/robot/robot_pawn = pawn
	if(!istype(robot_pawn))
		return list()
	if(ai_api_cyborg_has_default_model(robot_pawn))
		return list(AI_API_TOOL_GROUP_MODEL_CHOICE)
	var/list/active = list(AI_API_TOOL_GROUP_WORK)
	if(ai_api_cyborg_has_item(robot_pawn, /obj/item, /datum/component/surgery_initiator))
		active += AI_API_TOOL_GROUP_SURGERY
	if(ai_api_cyborg_can_build(robot_pawn))
		active += AI_API_TOOL_GROUP_BUILD
	if(ai_api_cyborg_has_item(robot_pawn, /obj/item/construction/rcd))
		active += AI_API_TOOL_GROUP_DECONSTRUCT
	if(ai_api_cyborg_has_wire_tools(robot_pawn))
		active += AI_API_TOOL_GROUP_WIRES
	return active
