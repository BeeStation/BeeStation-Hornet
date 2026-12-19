// Springing a trap: bolt the doors and arm the turrets with the same helpers the AI's own tools use, then tell the brain once.

/// Returns the turret tool whose checks and panel actions the trap reuses. One shared instance: it keeps no state.
/proc/ai_api_trap_turret_helper()
	var/static/datum/ai_api_tool/awareness/control/turret_control/helper
	if(!helper)
		helper = new
	return helper

/// Returns the door tool whose checks and bolt action the trap reuses. One shared instance. Set its handles before it describes a door.
/proc/ai_api_trap_door_helper()
	var/static/datum/ai_api_tool/awareness/control/door_control/helper
	if(!helper)
		helper = new
	return helper

/// Returns why the AI cannot act now, or null.
/proc/ai_api_trap_control_problem(mob/living/silicon/ai/ai)
	var/problem = ai.ai_api_problem(FALSE)
	if(problem)
		return problem
	if(ai.control_disabled)
		return "your wireless control is disabled"
	return null

/// Returns why the airlock cannot be bolted by the AI, or null. Unlike a click, it also names a cut bolt wire.
/proc/ai_api_trap_bolt_problem(mob/living/silicon/ai/ai, obj/machinery/door/airlock/door)
	var/datum/ai_api_tool/awareness/control/door_control/helper = ai_api_trap_door_helper()
	helper.handles = ai_api_handle_table_of(ai)
	var/problem = helper.get_door_problem(ai, door)
	if(problem)
		return problem
	if(door.wires.is_cut(WIRE_BOLTS))
		return "The [helper.describe_door(door)]'s bolt wire is cut, so it cannot be bolted. It needs repairing by someone on site."
	return null

/// Checks the trap and springs it if it should. leaving is someone who is just leaving the room and does not count as a bystander.
/datum/ai_api_trap/proc/try_spring(atom/movable/leaving)
	if(state == AI_API_TRAP_SPRUNG || QDELETED(brain) || !brain.is_attached())
		return
	if(QDELETED(target) || !(get_area(target) in areas))
		return
	if(abort_on_bystanders && length(get_bystanders(leaving)))
		wait_for_bystanders()
		return
	spring()

/// Returns the other people in the room: living humans, apart from the target and anyone leaving. Silicons (the AI and cyborgs) never count: the turrets ignore them, and a cyborg may escort the target in.
/datum/ai_api_trap/proc/get_bystanders(atom/movable/leaving)
	var/list/found = list()
	for(var/mob/living/carbon/human/candidate in (candidate_pool || GLOB.alive_mob_list))
		if(candidate == target || candidate == leaving || candidate.stat == DEAD)
			continue
		if(get_area(candidate) in areas)
			found += candidate
	return found

/// Holds the trap until the bystanders go, and tells the brain once.
/datum/ai_api_trap/proc/wait_for_bystanders()
	if(state == AI_API_TRAP_ARMED)
		state = AI_API_TRAP_WAITING
		listen_to_areas()
	if(told_waiting)
		return
	told_waiting = TRUE
	tell_brain("[target_name] is in [area_name] but others are too, so the trap is holding. It springs when they leave, or ends in [get_seconds_left()]s. set_trap cancel=true ends it.")

/// Springs the trap: turrets on at once, open doors close, and the doors bolt a moment later so they are shut when the bolts drop.
/datum/ai_api_trap/proc/spring()
	state = AI_API_TRAP_SPRUNG
	stop_listening()
	var/mob/living/silicon/ai/ai = brain.pawn
	var/problem = istype(ai) ? ai_api_trap_control_problem(ai) : "you have no AI body"
	if(problem)
		finish("Trap on [target_name] in [area_name] could not spring: [problem].", AI_API_PRIORITY_URGENT)
		return
	usr = ai // The panel's own checks read usr.
	var/turrets_text = arm_turrets(ai)
	close_open_doors(ai)
	bolt_turrets_text = turrets_text
	bolt_timer = addtimer(CALLBACK(src, PROC_REF(bolt_doors), turrets_text), AI_API_TRAP_BOLT_DELAY, TIMER_STOPPABLE)

/// Turns the turrets on in the trap's mode through the panel's own action. Returns what to tell the brain about them.
/datum/ai_api_trap/proc/arm_turrets(mob/living/silicon/ai/ai)
	var/datum/ai_api_tool/awareness/control/turret_control/helper = ai_api_trap_turret_helper()
	var/mode = lethal ? AI_API_TURRET_LETHAL : AI_API_TURRET_STUN
	var/armed = 0
	var/list/problems = list()
	for(var/obj/machinery/turretid/panel as anything in panels)
		if(QDELETED(panel))
			continue
		var/problem = helper.get_panel_problem(ai, panel) || helper.apply_action(ai, panel, AI_API_TURRET_ON) || helper.apply_action(ai, panel, mode)
		if(problem)
			problems += problem
		else
			armed++
	if(armed)
		return "turrets [lethal ? "lethal" : "stun"]"
	return "the turrets did NOT arm ([length(problems) ? problems[1] : "their control panels are gone"])"

/// Closes the doors that stand open, each on its own so none waits for another.
/datum/ai_api_trap/proc/close_open_doors(mob/living/silicon/ai/ai)
	var/datum/ai_api_tool/awareness/control/door_control/helper = ai_api_trap_door_helper()
	helper.handles = ai_api_handle_table_of(ai)
	for(var/obj/machinery/door/airlock/door as anything in doors)
		if(!QDELETED(door) && !door.density && !door.locked)
			INVOKE_ASYNC(helper, TYPE_PROC_REF(/datum/ai_api_tool/awareness/control/door_control, open_or_close), ai, door, FALSE)

/// Bolts every door and tells the brain, urgently, what the trap did. Ends the trap.
/datum/ai_api_trap/proc/bolt_doors(turrets_text)
	bolt_timer = null
	if(QDELETED(brain) || !brain.is_attached())
		qdel(src)
		return
	var/mob/living/silicon/ai/ai = brain.pawn
	var/datum/ai_api_tool/awareness/control/door_control/helper = ai_api_trap_door_helper()
	helper.handles = ai_api_handle_table_of(ai)
	usr = ai // The door's own checks read usr.
	var/bolted = 0
	var/open = 0
	var/list/failed = list()
	for(var/obj/machinery/door/airlock/door as anything in doors)
		if(QDELETED(door))
			failed += "a removed door"
			continue
		var/problem = ai_api_trap_bolt_problem(ai, door)
		var/datum/ai_api_tool_result/result = problem ? null : helper.bolt_or_unbolt(ai, door, TRUE)
		if(problem || result.is_error)
			failed += brain.escape_untrusted_text(door.name, AI_API_TRAP_MAX_NAME_LENGTH)
			continue
		bolted++
		if(!door.density)
			open++
	var/doors_text = bolted == length(doors) ? "doors bolted" : "[bolted] of [length(doors)] doors bolted (not: [english_list(failed)])"
	if(open)
		doors_text = "[doors_text], [open] still open"
	finish("Trap sprung on [target_name] in [area_name]: [doors_text], [turrets_text].", AI_API_PRIORITY_URGENT)
