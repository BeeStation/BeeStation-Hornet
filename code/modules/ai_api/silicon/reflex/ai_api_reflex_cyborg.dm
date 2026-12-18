/// Shared code of the reflexes of a cyborg.
/datum/ai_api_reflex/cyborg
	audience = AI_API_REFLEX_AUDIENCE_CYBORG

/// Returns the cyborg the reflexes protect, or null.
/datum/ai_api_reflex/cyborg/proc/get_borg()
	var/mob/living/silicon/robot/borg = owner?.brain?.pawn
	return istype(borg) ? borg : null

/// Returns the cyborg's task controller, or null.
/datum/ai_api_reflex/cyborg/proc/get_controller()
	var/mob/living/silicon/robot/borg = get_borg()
	return borg ? ai_api_get_cyborg_controller(borg) : null

/// Returns TRUE if the mob is the cyborg's own AI or another cyborg of that AI, which the reflexes never run from.
/datum/ai_api_reflex/cyborg/proc/is_friendly(mob/who)
	var/mob/living/silicon/robot/borg = get_borg()
	if(!borg?.connected_ai)
		return FALSE
	if(who == borg.connected_ai)
		return TRUE
	var/mob/living/silicon/robot/other = who
	return istype(other) && other.connected_ai == borg.connected_ai

/// Runs away from the thing to a tile out of its way, like cyborg_flee. Returns what happened as a sentence.
/datum/ai_api_reflex/cyborg/proc/run_from(atom/threat, label)
	var/mob/living/silicon/robot/borg = get_borg()
	var/datum/ai_api_tool/borg_action/flee/flee_tool = get_tool("cyborg_flee")
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller()
	if(!borg || !flee_tool || !controller)
		return "You could not run: no way to start moving."
	var/turf/refuge = flee_tool.find_refuge(borg, threat)
	if(!refuge)
		return "You found nowhere to run to."
	if(!controller.start_task(AI_API_BORG_TASK_FLEE, refuge, "Fleeing from [label]", "You got away from [label].", AI_API_BORG_FLEE_TIMEOUT))
		return "You could not start running."
	return "You are fleeing toward [flee_tool.describe_location(refuge)]."

/// Tells the cyborg's AI that the cyborg reflexed, in one line, if that AI plays by the API.
/datum/ai_api_reflex/cyborg/proc/tell_ai(text)
	var/mob/living/silicon/robot/borg = get_borg()
	var/datum/ai_api_brain/ai/ai_brain = borg?.connected_ai?.ai_api_brain
	var/datum/ai_api_reflex/ai/cyborg_attacked/relay = ai_brain?.get_reflexes().find("cyborg_attacked")
	relay?.relay(borg, text)

/datum/ai_api_reflex/cyborg/report(text)
	..()
	tell_ai(text)

/// Hurt by a mob: run, fight back or hold.
/datum/ai_api_reflex/cyborg/on_attacked
	name = "on_attacked"
	description = "A mob damages you: flee from it, fight_back with your active item (your choice only), or hold your task."
	trigger_signals = COMSIG_LIVING_ADJUST_STANDARD_DAMAGE_TYPES
	response_options = list("flee", "fight_back", "hold")
	reports_damage = TRUE

/datum/ai_api_reflex/cyborg/on_attacked/on_signal(datum/source, damage_type, amount, forced)
	SIGNAL_HANDLER
	if(amount <= 0 || !ready())
		return
	var/mob/living/attacker = owner.get_attacker()
	if(!attacker) // Damage with no attacker is the plain damage event's job.
		return
	start_cooldown()
	INVOKE_ASYNC(src, PROC_REF(react), attacker, damage_type, round(amount))

/// Does the response, then tells the brain.
/datum/ai_api_reflex/cyborg/on_attacked/proc/react(mob/living/attacker, damage_type, amount)
	var/mob/living/silicon/robot/borg = get_borg()
	if(!borg || QDELETED(attacker))
		return
	var/who = describe_mob(attacker)
	var/did = "You held your task."
	if(is_friendly(attacker))
		did = "That is your own AI's side, so you did not react."
	else if(response == "flee")
		did = run_from(attacker, who)
	else if(response == "fight_back")
		did = fight_back(borg, attacker, who)
	report("[who] hit you (-[amount] [damage_type]). [did]")

/// Starts hitting the attacker with the active item, if there is one.
/datum/ai_api_reflex/cyborg/on_attacked/proc/fight_back(mob/living/silicon/robot/borg, mob/living/attacker, label)
	var/datum/ai_controller/ai_api_cyborg/controller = get_controller()
	if(!borg.get_active_held_item() || !controller)
		return "You have no weapon equipped, so you did not fight back."
	if(!controller.start_task(AI_API_BORG_TASK_ENGAGE, attacker, "Fighting back against [label]", "[label] is down.", AI_API_BORG_COMBAT_TIMEOUT))
		return "You could not start fighting back."
	controller.begin_chase(attacker)
	return "You are fighting back."

/// Battery nearly empty: go to a recharger.
/datum/ai_api_reflex/cyborg/on_low_cell
	name = "on_low_cell"
	description = "Your battery drops under 15%: walk to the nearest recharging station, or hold."
	trigger_signals = list(COMSIG_LIVING_LIFE)
	response_options = list("recharge", "hold")
	/// FALSE after firing, until the battery has recovered.
	var/armed = TRUE

/datum/ai_api_reflex/cyborg/on_low_cell/on_signal(datum/source, delta_time, times_fired)
	SIGNAL_HANDLER
	var/mob/living/silicon/robot/borg = get_borg()
	if(!borg?.cell)
		return
	var/percent = borg.cell.percent()
	if(percent >= AI_API_REFLEX_CELL_REARM_PERCENT)
		armed = TRUE
		return
	if(!armed || percent >= AI_API_REFLEX_LOW_CELL_PERCENT || !ready())
		return
	armed = FALSE
	start_cooldown()
	INVOKE_ASYNC(src, PROC_REF(react), round(percent))

/// Does the response, then tells the brain.
/datum/ai_api_reflex/cyborg/on_low_cell/proc/react(percent)
	var/did = "You held your task."
	var/datum/ai_api_tool/borg_action/recharge/recharge_tool = get_tool("cyborg_recharge")
	if(response == "recharge" && recharge_tool)
		var/datum/ai_api_tool_result/result = recharge_tool.execute(owner.brain, list())
		did = result.is_error ? "You tried to recharge but could not: [result.text]" : result.text
	report("battery at [percent]%. [did]")

/// Set on fire: step away from the flames.
/datum/ai_api_reflex/cyborg/on_fire
	name = "on_fire"
	description = "You catch fire: step away from the flames to open floor, or hold."
	trigger_signals = list(COMSIG_LIVING_IGNITED)
	response_options = list("step_away", "hold")

/datum/ai_api_reflex/cyborg/on_fire/on_signal(datum/source)
	SIGNAL_HANDLER
	if(!ready())
		return
	start_cooldown()
	INVOKE_ASYNC(src, PROC_REF(react))

/// Does the response, then tells the brain.
/datum/ai_api_reflex/cyborg/on_fire/proc/react()
	var/mob/living/silicon/robot/borg = get_borg()
	if(!borg)
		return
	var/did = response == "step_away" ? run_from(get_turf(borg), "the fire") : "You held your task."
	report("you are on fire. [did]")

/// An EMP hit: stop what you are doing.
/datum/ai_api_reflex/cyborg/on_emp
	name = "on_emp"
	description = "An EMP hits you: stop your current task, or hold it."
	trigger_signals = list(COMSIG_ATOM_EMP_ACT)
	response_options = list("stop", "hold")

/datum/ai_api_reflex/cyborg/on_emp/on_signal(datum/source, severity, protection)
	SIGNAL_HANDLER
	if(!ready())
		return
	start_cooldown()
	var/did = "You held your task."
	if(response == "stop")
		get_controller()?.stop_task()
		did = "You stopped what you were doing."
	report("an EMP hit you (severity [severity]). [did]")

/// Grabbed by someone: break free.
/datum/ai_api_reflex/cyborg/on_grabbed
	name = "on_grabbed"
	description = "Someone pulls or grabs you: try to break free (resist), or hold."
	trigger_signals = list(COMSIG_MOVABLE_PULLED)
	response_options = list("resist", "hold")

/datum/ai_api_reflex/cyborg/on_grabbed/on_signal(datum/source, atom/puller)
	SIGNAL_HANDLER
	if(!isliving(puller) || !ready() || is_friendly(puller))
		return
	start_cooldown()
	INVOKE_ASYNC(src, PROC_REF(react), puller)

/// Does the response, then tells the brain.
/datum/ai_api_reflex/cyborg/on_grabbed/proc/react(mob/living/puller)
	var/mob/living/silicon/robot/borg = get_borg()
	if(!borg || QDELETED(puller))
		return
	var/did = "You held still."
	if(response == "resist")
		borg.resist_grab()
		did = borg.pulledby ? "You tried to break free but are still held." : "You broke free."
	report("[describe_mob(puller)] grabbed you. [did]")

/// Flashed or EMP-like overload of the sensors: stop what you are doing.
/datum/ai_api_reflex/cyborg/on_flashed
	name = "on_flashed"
	description = "A flash overwhelms your sensors: stop your current task, or hold it."
	trigger_signals = list(COMSIG_AI_API_SILICON_FLASHED)
	response_options = list("stop", "hold")

/datum/ai_api_reflex/cyborg/on_flashed/on_signal(datum/source)
	SIGNAL_HANDLER
	if(!ready())
		return
	start_cooldown()
	var/did = "You held your task."
	if(response == "stop")
		get_controller()?.stop_task()
		did = "You stopped what you were doing."
	report("a flash overwhelmed your sensors. [did]")
