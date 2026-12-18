/**
 * Runs tgui interfaces for the clientless AI with the checks a player AI gets.
 *
 * Option A of the design: a /datum/tgui is created for (AI, object, interface) but never opened, so no window or
 * client is needed. Its New() reads the object's own ui_state(), process_status() asks the object's own ui_status()
 * for that state, and ui_act() is called with the same arguments tgui's on_message() passes, with usr set to the AI.
 * Nothing in the object's own checks is skipped or replaced. The bridge only adds refusals on top of them.
 *
 * Why not on_message(): it needs a window, and the tgui window code only exists for clients.
 * Why not replicate on_message by hand: on_message is exactly "process_status(), then ui_act()", which this does.
 */
GLOBAL_DATUM_INIT(ai_api_ui_bridge, /datum/ai_api_ui_bridge, new)
GLOBAL_PROTECT(ai_api_ui_bridge)

/datum/ai_api_ui_bridge

/// Returns the state types the AI may never use, as a typecache. Admin, debug, mentor and pre-game states.
/datum/ai_api_ui_bridge/proc/get_blocked_states()
	var/static/list/blocked_states = typecacheof(list(
		/datum/ui_state/admin_state,
		/datum/ui_state/debug_state,
		/datum/ui_state/admin_holder_state,
		/datum/ui_state/mentor_state,
		/datum/ui_state/new_player_state,
		/datum/ui_state/pre_auth_state,
		/datum/ui_state/never_state,
		/datum/ui_state/observer_state,
	))
	return blocked_states

/**
 * Lets the clientless silicon be judged by tgui states as if it had a client. Only tgui's own checks look at the trait.
 * The trait stays until release_user() removes it: a brain that lets go of its pawn (a detach) must call that.
 */
/datum/ai_api_ui_bridge/proc/prepare_user(mob/living/silicon/user)
	ADD_TRAIT(user, TRAIT_PRESERVE_UI_WITHOUT_CLIENT, AI_API_UI_TRAIT_SOURCE)

/// Removes what prepare_user() gave the silicon, so a player who takes the body over is judged by their own client.
/datum/ai_api_ui_bridge/proc/release_user(mob/living/silicon/user)
	REMOVE_TRAIT(user, TRAIT_PRESERVE_UI_WITHOUT_CLIENT, AI_API_UI_TRAIT_SOURCE)

/// Returns why the silicon cannot be a tgui user at all right now, or null.
/datum/ai_api_ui_bridge/proc/get_user_problem(mob/living/silicon/user)
	if(!istype(user) || QDELETED(user))
		return "You have no body to use interfaces with."
	if(user.client)
		return "A player controls this body, so you cannot use interfaces through it."
	return user.ai_api_ui_problem()

/// Returns why the interface cannot be open, for objects whose ui_interact refuses to open it. Null if nothing is known to stop it.
/datum/ai_api_ui_bridge/proc/get_precondition_problem(datum/target)
	if(!istype(target, /obj/item/modular_computer))
		return null
	var/obj/item/modular_computer/computer = target
	if(!computer.enabled)
		return "That computer is switched off. Switch it on first if you can reach its power control."
	return null

/// Returns why a machine refuses the AI by the rules a player AI's click goes through (power, panel, silicon access, vetoes), or null.
/datum/ai_api_ui_bridge/proc/get_machine_problem(mob/living/silicon/user, datum/target)
	if(!istype(target, /obj/machinery))
		return null
	var/obj/machinery/machine = target
	if(!machine.can_interact(user))
		return "The [machine.name] will not let you use it: it is unpowered, broken, has its panel open or does not accept silicon control. Try another machine, or restore its power."
	return get_air_alarm_problem(target)

/// Returns why an air alarm refuses silicon control, in words the model can act on, or null. The alarm's own ui_status and ui_act still decide.
/datum/ai_api_ui_bridge/proc/get_air_alarm_problem(datum/target)
	var/obj/machinery/airalarm/alarm = target
	if(!istype(alarm))
		return null
	if(alarm.aidisabled)
		return "The [alarm.name] has AI control switched off (its AI control wire is cut), so no silicon can use it remotely. An engineer must mend the wire, or use it in person."
	if(alarm.shorted)
		return "The [alarm.name] is shorted out and cannot be used until it is repaired."
	return null

/**
 * Returns why the AI may not use the interface of target, or null if it may.
 *
 * Checks in order: the registry knows the object and it is not admin-only, its own ui_state is not a blocked state,
 * the AI can be a tgui user, a machine's own can_interact allows the AI, and the object's own ui_status for that state is UI_INTERACTIVE.
 */
/datum/ai_api_ui_bridge/proc/get_refusal(mob/living/silicon/user, datum/target)
	if(QDELETED(target))
		return "That no longer exists. Call list_interfaces for current targets."
	var/datum/ai_api_ui_info/info = GLOB.ai_api_ui_registry.get_info(target)
	if(info.restricted)
		return "That interface is administrator-only and cannot be used by you. Choose a different target from list_interfaces."
	if(!info.has_actions())
		return "No usable interface is known for that. Choose a target from list_interfaces."
	var/user_problem = get_user_problem(user)
	if(user_problem)
		return user_problem
	var/precondition_problem = get_precondition_problem(target)
	if(precondition_problem)
		return precondition_problem
	var/datum/ui_state/state = target.ui_state(user)
	if(!state || is_type_in_typecache(state, get_blocked_states()))
		return "That interface is restricted and cannot be used by you. Choose a different target from list_interfaces."
	var/machine_problem = get_machine_problem(user, target)
	if(machine_problem)
		return machine_problem
	prepare_user(user)
	if(target.ui_status(user, state) != UI_INTERACTIVE)
		return "You cannot reach that right now: it is out of your reach or switched off. Move your eye near it and make sure it has power, then retry."
	return null

/// Returns a tgui datum for the AI and target that was never opened, with its status processed, or null if the target is refused.
/datum/ai_api_ui_bridge/proc/create_ui(mob/living/silicon/user, datum/target)
	if(get_refusal(user, target))
		return null
	var/datum/ai_api_ui_info/info = GLOB.ai_api_ui_registry.get_info(target)
	var/datum/tgui/ui = new(user, target, info.interface || "unknown")
	ui.process_status()
	return ui

/// Returns list("data", "static_data") as the interface would send them to the AI, or null if the AI may not read them.
/datum/ai_api_ui_bridge/proc/read_data(mob/living/silicon/user, datum/target)
	if(get_refusal(user, target))
		return null
	var/list/result = list("data" = null, "static_data" = null)
	try
		result["data"] = target.ui_data(user)
		result["static_data"] = target.ui_static_data(user)
	catch(var/exception/failure)
		stack_trace("AI API ui read failed for [target.type]: [failure]")
	return result

/**
 * Runs ui_act of target as the AI, the way tgui's on_message does. Returns list("refused" = reason) if it was not
 * run, else list("result" = what ui_act returned, "ran" = TRUE). The action must already be in the registry.
 */
/datum/ai_api_ui_bridge/proc/run_action(mob/living/silicon/user, datum/target, action, list/params)
	var/datum/tgui/ui = create_ui(user, target)
	if(!ui)
		return list("refused" = get_refusal(user, target) || "That interface cannot be opened right now. Call list_interfaces to check it.")
	if(ui.status != UI_INTERACTIVE)
		qdel(ui)
		return list("refused" = "You cannot reach that right now. Move your eye near it, make sure it has power, then retry.")
	var/mob/previous_usr = usr
	usr = user
	var/result = FALSE
	var/failed = FALSE
	try
		result = target.ui_act(action, params, ui, ui.state)
	catch(var/exception/failure)
		stack_trace("AI API ui_act [action] failed for [target.type]: [failure]")
		failed = TRUE
	usr = previous_usr
	if(failed)
		if(!QDELETED(ui))
			qdel(ui)
		return list("refused" = "The machine hit an internal error running [action], so nothing was done. Retry with different params, or use another approach.")
	if(result && !QDELETED(target))
		SStgui.update_uis(target)
	if(!QDELETED(ui))
		qdel(ui)
	return list("result" = !!result, "ran" = TRUE)
