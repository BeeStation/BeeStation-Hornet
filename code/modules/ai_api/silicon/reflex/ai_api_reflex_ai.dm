/// Shared code of the reflexes of an AI core.
/datum/ai_api_reflex/ai
	audience = AI_API_REFLEX_AUDIENCE_AI

/// Returns the AI body the reflexes protect, or null.
/datum/ai_api_reflex/ai/proc/get_ai()
	var/mob/living/silicon/ai/ai_pawn = owner?.brain?.pawn
	return istype(ai_pawn) ? ai_pawn : null

/// The core is hit by a mob: bolt or lock down the doors of its area.
/datum/ai_api_reflex/ai/core_attacked
	name = "core_attacked"
	description = "A mob damages your core: bolt the airlocks of the core's area (bolt), also electrify them (lockdown, your choice only), or only report (none)."
	trigger_signals = COMSIG_LIVING_ADJUST_STANDARD_DAMAGE_TYPES
	response_options = list("bolt", "none", "lockdown")
	reports_damage = TRUE

/datum/ai_api_reflex/ai/core_attacked/on_signal(datum/source, damage_type, amount, forced)
	SIGNAL_HANDLER
	if(amount <= 0 || !ready())
		return
	var/mob/living/attacker = owner.get_attacker()
	if(!attacker)
		return
	start_cooldown()
	INVOKE_ASYNC(src, PROC_REF(react), attacker, damage_type, round(amount))

/// Does the response, then tells the brain.
/datum/ai_api_reflex/ai/core_attacked/proc/react(mob/living/attacker, damage_type, amount)
	var/mob/living/silicon/ai/ai_pawn = get_ai()
	if(!ai_pawn || QDELETED(attacker))
		return
	var/did = "You did not lock any doors."
	if(response != "none")
		did = lock_doors(ai_pawn, response == "lockdown")
	report("[describe_mob(attacker)] hit your core (-[amount] [damage_type]). [did]")

/// Bolts, and with electrify also shocks, the airlocks of the core's area. Returns what happened as a sentence.
/datum/ai_api_reflex/ai/core_attacked/proc/lock_doors(mob/living/silicon/ai/ai_pawn, electrify)
	var/datum/ai_api_tool/awareness/control/door_control/door_tool = get_tool("door_control")
	var/area/core_area = get_area(ai_pawn)
	if(!door_tool || !core_area)
		return "You could not lock any doors: no door control."
	door_tool.handles = ai_api_handle_table_of(ai_pawn)
	usr = ai_pawn // The click procs read it.
	var/bolted = 0
	var/shocked = 0
	for(var/obj/machinery/door/airlock/door as anything in SSmachines.get_machines_by_type(/obj/machinery/door/airlock))
		if(bolted >= AI_API_REFLEX_MAX_DOORS)
			break
		if(get_area(door) != core_area || door_tool.get_door_problem(ai_pawn, door))
			continue
		if(!door_tool.bolt_or_unbolt(ai_pawn, door, TRUE).is_error)
			bolted++
		if(electrify && !door_tool.set_electrified(ai_pawn, door, TRUE).is_error)
			shocked++
	return "You bolted [bolted] airlocks in [strip_html_simple(core_area.name, AI_API_REFLEX_MAX_NAME_LENGTH)][electrify ? " and electrified [shocked]" : ""]."

/// One of your cyborgs reflexed: its event, passed on in one line so you can direct it.
/datum/ai_api_reflex/ai/cyborg_attacked
	name = "cyborg_attacked"
	description = "One of your cyborgs fires a reflex (attacked, burning, grabbed...): you get its event in one line. Turn it off to stop them."
	response_options = list("none")
	cooldown = 0

/// Queues the line about a cyborg's reflex.
/datum/ai_api_reflex/ai/cyborg_attacked/proc/relay(mob/living/silicon/robot/borg, text)
	if(!enabled || !ready())
		return
	var/datum/ai_api_brain/silicon/brain = owner.brain
	brain.queue_event(AI_API_EVENT_REFLEX, "Your cyborg [brain.escape_untrusted_text(borg.real_name, AI_API_SILICON_MAX_NAME_LENGTH)] reflexed: [text] Direct it.")

/// The core is low on health: shunt into a hacked APC at once.
/datum/ai_api_reflex/ai/core_low_shunt
	name = "core_low_shunt"
	description = "Malfunctioning AI only. Your core falls under the percentage: shunt into your preferred hacked APC, or the one farthest from the core."
	trigger_signals = COMSIG_LIVING_ADJUST_STANDARD_DAMAGE_TYPES
	response_options = list("shunt")
	default_enabled = FALSE
	enabled = FALSE
	uses_threshold = TRUE
	default_threshold = AI_API_REFLEX_DEFAULT_SHUNT_PERCENT
	/// Area name of the APC to shunt into, or empty for the hacked APC farthest from the core.
	var/preferred_apc

/// Returns why the AI cannot shunt, or null if it can. Used when the reflex is set and when it fires.
/datum/ai_api_reflex/ai/core_low_shunt/proc/get_problem(mob/living/silicon/ai/ai_pawn)
	if(!ai_api_get_malf_datum(ai_pawn))
		return "Only a malfunctioning AI can shunt. This reflex is not for you."
	var/mob/living/silicon/ai/core = ai_pawn.parent || ai_pawn
	if(!core.can_shunt)
		return "You cannot shunt: the Robotic Factory module removed it."
	if(!length(ai_api_get_hacked_apcs(ai_pawn)))
		return "You have hacked no APCs to shunt into. Hack one with malf_hack_apc first."
	return null

/datum/ai_api_reflex/ai/core_low_shunt/on_signal(datum/source, damage_type, amount, forced)
	SIGNAL_HANDLER
	var/mob/living/silicon/ai/ai_pawn = get_ai()
	if(amount <= 0 || !ai_pawn || ai_pawn.parent || istype(ai_pawn.loc, /obj/machinery/power/apc) || !ready())
		return
	var/health_percent = ai_pawn.maxHealth ? round(100 * (ai_pawn.health - amount) / ai_pawn.maxHealth) : 0 // The signal comes before the damage.
	if(health_percent >= threshold)
		return
	start_cooldown()
	INVOKE_ASYNC(src, PROC_REF(react), ai_pawn, health_percent)

/// Shunts and tells the brain.
/datum/ai_api_reflex/ai/core_low_shunt/proc/react(mob/living/silicon/ai/ai_pawn, health_percent)
	var/problem = get_problem(ai_pawn)
	var/datum/ai_api_tool/malf/shunt/shunt_tool = get_tool("malf_shunt")
	var/obj/machinery/power/apc/apc = problem || !shunt_tool ? null : pick_apc(ai_pawn)
	if(!apc)
		report("core at [health_percent]%. You could not shunt: [problem || "no usable hacked APC."]")
		return
	var/area_name = get_area_name(apc)
	var/datum/ai_api_tool_result/result = shunt_tool.enter_apc(owner.brain, ai_pawn, area_name)
	owner.sync_pawn()
	if(result.is_error)
		report("core at [health_percent]%. You tried to shunt but could not: [result.text]")
		return
	report("core at [health_percent]%, you shunted into the [area_name] APC.")

/// Returns the preferred hacked APC if it can take the AI, else the usable one farthest from the core, or null.
/datum/ai_api_reflex/ai/core_low_shunt/proc/pick_apc(mob/living/silicon/ai/ai_pawn)
	var/datum/ai_api_tool/malf/shunt/shunt_tool = get_tool("malf_shunt")
	var/obj/machinery/power/apc/farthest
	for(var/obj/machinery/power/apc/apc as anything in ai_api_get_hacked_apcs(ai_pawn))
		if(shunt_tool.get_apc_problem(apc))
			continue
		if(preferred_apc && lowertext(get_area_name(apc)) == lowertext(preferred_apc))
			return apc
		if(!farthest || get_dist(ai_pawn, apc) > get_dist(ai_pawn, farthest))
			farthest = apc
	return farthest

/datum/ai_api_reflex/ai/core_low_shunt/get_state_text()
	. = ..()
	if(enabled && preferred_apc)
		. += " into [preferred_apc]"

/datum/ai_api_reflex/ai/core_low_shunt/is_changed()
	return ..() || !!preferred_apc
