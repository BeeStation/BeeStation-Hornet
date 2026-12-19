/**
 * One trap a brain set: turrets turned off as bait, and a person it waits for.
 *
 * It listens for the person to walk into the room (the game's own area-entry signal, no polling). When they are in, and the rule for
 * bystanders allows it, the springing code in ai_api_trap_spring.dm bolts the doors and arms the turrets without a model turn.
 * Deleting the trap stops everything it listens to.
 */
/datum/ai_api_trap
	/// The brain that set the trap. It is told when the trap springs, waits or ends.
	var/datum/ai_api_brain/silicon/brain
	/// The person the trap waits for.
	var/mob/living/target
	/// The areas that make up the room.
	var/list/area/areas
	/// The control panels of the room's turrets that the AI can use.
	var/list/obj/machinery/turretid/panels
	/// The airlocks bolted when the trap springs.
	var/list/obj/machinery/door/airlock/doors
	/// TRUE if the turrets are set to lethal when it springs, FALSE for stun.
	var/lethal = FALSE
	/// TRUE if the trap holds while anyone else is in the room.
	var/abort_on_bystanders = TRUE
	/// One of the AI_API_TRAP_* states.
	var/state = AI_API_TRAP_ARMED
	/// TRUE once the brain was told the trap is waiting for bystanders to leave, so it is told only once.
	var/told_waiting = FALSE
	/// world.time at which the trap ends by itself.
	var/expires_at = 0
	/// The timer that ends the trap.
	var/expiry_timer
	/// Only for tests: the people checked for bystanders instead of every living mob, so a test controls exactly who is present. Null in play.
	var/list/candidate_pool
	/// The timer that bolts the doors a moment after the trap sprang, or null.
	var/bolt_timer
	/// What the bolt step tells the brain about the turrets.
	var/bolt_turrets_text = ""
	/// The target's name as an event shows it. Already escaped.
	var/target_name = ""
	/// The room's name as an event shows it. Already escaped.
	var/area_name = ""

/datum/ai_api_trap/New(datum/ai_api_brain/silicon/brain, mob/living/target, list/areas, list/panels, list/doors, lethal, abort_on_bystanders, seconds)
	. = ..()
	src.brain = brain
	src.target = target
	src.areas = areas
	src.panels = panels
	src.doors = doors
	src.lethal = lethal
	src.abort_on_bystanders = abort_on_bystanders
	target_name = brain.escape_untrusted_text(target.name, AI_API_TRAP_MAX_NAME_LENGTH)
	var/area/first_area = areas[1]
	area_name = brain.escape_untrusted_text(ai_api_display_name(first_area.name), AI_API_TRAP_MAX_NAME_LENGTH)
	expires_at = world.time + seconds * (1 SECONDS)
	expiry_timer = addtimer(CALLBACK(src, PROC_REF(on_expired)), seconds * (1 SECONDS), TIMER_STOPPABLE)
	brain.get_traps().Add(src)
	RegisterSignal(target, COMSIG_ENTER_AREA, PROC_REF(on_target_entered))
	RegisterSignals(target, list(COMSIG_QDELETING, COMSIG_LIVING_DEATH), PROC_REF(on_target_gone))
	RegisterSignal(brain, COMSIG_QDELETING, PROC_REF(on_brain_gone))

/datum/ai_api_trap/Destroy()
	stop_listening()
	deltimer(bolt_timer)
	bolt_timer = null
	if(brain)
		UnregisterSignal(brain, COMSIG_QDELETING)
		brain.get_traps().Remove(src)
	brain = null
	target = null
	areas = null
	panels = null
	doors = null
	return ..()

/// Stops the expiry timer and everything the trap listens to, except its brain.
/datum/ai_api_trap/proc/stop_listening()
	deltimer(expiry_timer)
	expiry_timer = null
	if(target)
		UnregisterSignal(target, list(COMSIG_ENTER_AREA, COMSIG_QDELETING, COMSIG_LIVING_DEATH))
	stop_listening_to_areas()

/// Stops listening for people leaving the room.
/datum/ai_api_trap/proc/stop_listening_to_areas()
	for(var/area/room as anything in areas)
		UnregisterSignal(room, COMSIG_AREA_EXITED)

/// Starts listening for people leaving the room, so a trap held back by a bystander can spring when they go.
/datum/ai_api_trap/proc/listen_to_areas()
	for(var/area/room as anything in areas)
		RegisterSignal(room, COMSIG_AREA_EXITED, PROC_REF(on_area_exited))

/// The target moved into an area: a trap springs if it is the room.
/datum/ai_api_trap/proc/on_target_entered(datum/source, area/new_area)
	SIGNAL_HANDLER
	if(new_area in areas)
		INVOKE_ASYNC(src, PROC_REF(try_spring), null)

/// Someone left the room: a trap that waited for bystanders looks again, ignoring the one leaving.
/datum/ai_api_trap/proc/on_area_exited(datum/source, atom/movable/gone, direction)
	SIGNAL_HANDLER
	if(state == AI_API_TRAP_WAITING)
		INVOKE_ASYNC(src, PROC_REF(try_spring), gone)

/// The target died or is being deleted.
/datum/ai_api_trap/proc/on_target_gone(datum/source)
	SIGNAL_HANDLER
	finish("Trap on [target_name] in [area_name] cancelled: they are dead or gone. The turrets stay off until you switch them with turret_control.")

/// The time ran out.
/datum/ai_api_trap/proc/on_expired()
	expiry_timer = null
	finish("Trap on [target_name] in [area_name] expired without catching them. The turrets stay off until you switch them with turret_control.")

/// The brain is being deleted: nobody is left to tell.
/datum/ai_api_trap/proc/on_brain_gone(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/// Tells the brain what happened, as an event that does not wake it unless urgent. Does nothing if the brain is gone.
/datum/ai_api_trap/proc/tell_brain(text, priority = AI_API_PRIORITY_LOW)
	if(QDELETED(brain) || !brain.is_attached())
		return
	var/datum/ai_api_event/event = brain.queue_event_with_priority(AI_API_EVENT_TRAP, text, priority)
	if(event)
		event.info_only = priority != AI_API_PRIORITY_URGENT

/// Tells the brain the trap is over, and deletes it.
/datum/ai_api_trap/proc/finish(text, priority = AI_API_PRIORITY_LOW)
	tell_brain(text, priority)
	qdel(src)

/// Returns the seconds left, rounded up, for the plan and the state line.
/datum/ai_api_trap/proc/get_seconds_left()
	return max(0, CEILING((expires_at - world.time) / (1 SECONDS), 1))

/// The traps of the brain, oldest first. Absolute var path so the brain files do not need editing.
/datum/ai_api_brain/silicon/var/list/datum/ai_api_trap/traps

/// Returns the brain's traps, making the list on first use.
/datum/ai_api_brain/silicon/proc/get_traps()
	RETURN_TYPE(/list)
	if(!traps)
		traps = list()
	return traps

/// Returns the state line of the traps for the context block, or "" if there are none. Add it to get_context_sections().
/datum/ai_api_brain/silicon/proc/get_trap_section()
	if(!length(traps))
		return ""
	var/list/parts = list()
	for(var/datum/ai_api_trap/trap as anything in traps)
		parts += "[trap.target_name] in [trap.area_name] ([trap.get_seconds_left()]s left[trap.state == AI_API_TRAP_WAITING ? ", waiting for others to leave" : ""])"
	return "Traps armed: [parts.Join("; ")]"
