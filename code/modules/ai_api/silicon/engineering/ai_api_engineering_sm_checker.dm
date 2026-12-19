/// One line of the supermatter checklist.
/datum/ai_api_sm_step
	/// What the step is, in a few words.
	var/name
	/// AI_API_SM_DONE, AI_API_SM_MISSING or AI_API_SM_WARNING.
	var/status = AI_API_SM_DONE
	/// What the checker found.
	var/detail = ""
	/// What to do about it, one entry per machine: names the tool and the action.
	var/list/fixes = list()

/datum/ai_api_sm_step/New(name, status, detail, list/fixes)
	src.name = name
	src.status = status
	src.detail = detail
	src.fixes = fixes || list()

/**
 * Checks the startup steps of one supermatter engine, in the order setup must be done.
 *
 * The steps are built by the procs in the other sm_steps files. This file holds the shared helpers and the report.
 */
/datum/ai_api_sm_checker
	/// The engine found around the crystal.
	var/datum/ai_api_sm_engine/engine
	/// The steps, in order.
	var/list/datum/ai_api_sm_step/steps = list()
	/// Whether the reader is a cyborg: it gets cyborg tool names in the fixes.
	var/for_cyborg = FALSE
	/// The reader's handles, so machines in the report carry the handle the reader can use as a target.
	var/datum/ai_api_handle_table/handles
	/// Whether coolant is flowing, worked out once per run of the checks. Null until needed.
	var/coolant_flowing

/datum/ai_api_sm_checker/New(datum/ai_api_sm_engine/engine, for_cyborg = FALSE, datum/ai_api_handle_table/handles)
	src.engine = engine
	src.for_cyborg = for_cyborg
	src.handles = handles

/// Runs every check and returns the steps in order.
/datum/ai_api_sm_checker/proc/run_checks()
	steps = list()
	coolant_flowing = null
	steps += check_crystal()
	steps += check_coolant_source()
	steps += check_valves()
	steps += check_loop_pumps()
	steps += check_bypass()
	steps += check_freezers()
	steps += check_space_cooling()
	steps += check_loop_complete()
	steps += check_waste_pumps()
	steps += check_filters()
	steps += check_chamber_air()
	steps += check_alarm_vents()
	steps += check_alarm_scrubbers()
	steps += check_emitters()
	steps += check_vitals()
	return steps

/// Returns the first step that is MISSING, or null.
/datum/ai_api_sm_checker/proc/get_next_step()
	RETURN_TYPE(/datum/ai_api_sm_step)
	for(var/datum/ai_api_sm_step/step as anything in steps)
		if(step.status == AI_API_SM_MISSING)
			return step
	return null

/// Returns the first step that is WAIT, or null.
/datum/ai_api_sm_checker/proc/get_waiting_step()
	for(var/datum/ai_api_sm_step/step as anything in steps)
		if(step.status == AI_API_SM_WAIT)
			return step
	return null

/// Returns the checklist as text: a header, then one numbered line per step with its fixes under it.
/datum/ai_api_sm_checker/proc/render()
	var/done = 0
	for(var/datum/ai_api_sm_step/step as anything in steps)
		if(step.status == AI_API_SM_DONE)
			done++
	var/datum/ai_api_sm_step/next = get_next_step()
	var/turf/crystal_turf = get_turf(engine.crystal)
	var/datum/ai_api_sm_step/waiting = get_waiting_step()
	var/next_text = "No step is MISSING."
	if(next)
		next_text = "NEXT: step [steps.Find(next)], [next.name]. Do only the NEXT step; later steps can depend on it."
	else if(waiting)
		next_text = "No step is MISSING, but step [steps.Find(waiting)], [waiting.name], is WAIT: fix the WARNING steps before it first."
	var/list/lines = list("Supermatter at ([crystal_turf.x],[crystal_turf.y]) in [get_area_name(engine.crystal, TRUE)]: [done]/[length(steps)] steps DONE. [next_text]")
	for(var/i in 1 to length(steps))
		var/datum/ai_api_sm_step/step = steps[i]
		lines += "[i]. [step.status][step == next ? " [AI_API_SM_NEXT]" : ""] [step.name]: [step.detail]"
		if(step.status == AI_API_SM_DONE)
			continue
		for(var/fix_index in 1 to min(length(step.fixes), AI_API_SM_MAX_FIXES))
			lines += "   Fix: [step.fixes[fix_index]]"
		if(length(step.fixes) > AI_API_SM_MAX_FIXES)
			lines += "   ...and [length(step.fixes) - AI_API_SM_MAX_FIXES] more of the same kind after these."
	lines += "Run this again after each fix. The chamber air alarm is the last step before the emitters, and only once coolant flows. Emitters only once steps 1 to [length(steps) - 2] are DONE."
	return lines.Join("\n")

/// Returns "name (x,y)" for a thing, the way the model should name it.
/datum/ai_api_sm_checker/proc/where(atom/thing)
	var/turf/tile = get_turf(thing)
	return "[thing.name] [ai_api_handle_tag(handles, thing)] ([tile.x],[tile.y])"

/// Returns what the model passes as the target of a tool for the machine: its handle, or its name if it has none.
/datum/ai_api_sm_checker/proc/target_name(obj/machinery/machine)
	return handles?.issue(machine) || machine.name

/// Returns the machines named with their coordinates, joined, and "and N more" past the limit.
/datum/ai_api_sm_checker/proc/list_where(list/things)
	var/list/names = list()
	for(var/atom/thing as anything in things)
		if(length(names) >= AI_API_SM_MAX_LISTED)
			break
		names += where(thing)
	var/rest = length(things) - length(names)
	return "[names.Join("; ")][rest > 0 ? "; and [rest] more" : ""]"

/// Returns the fix text for switching a machine's power (pumps, filters, freezers) on or off.
/datum/ai_api_sm_checker/proc/fix_power(obj/machinery/machine, goal, turn_on = TRUE)
	if(for_cyborg)
		return "[goal]: cyborg_move_to ([machine.x],[machine.y]), then cyborg_interface_action target \"[target_name(machine)]\" action power (it toggles: read first)."
	return "[goal]: interface_set_power target \"[target_name(machine)]\" on [turn_on ? "true" : "false"]."

/// Returns the fix text for setting a pump's pressure.
/datum/ai_api_sm_checker/proc/fix_pressure(obj/machinery/machine, goal, pressure)
	if(for_cyborg)
		return "[goal]: cyborg_move_to ([machine.x],[machine.y]), then cyborg_interface_action target \"[target_name(machine)]\" action pressure params {pressure:[pressure]}."
	return "[goal]: interface_action target \"[target_name(machine)]\" action pressure params {pressure:[pressure]}."

/// Returns the fix text for a click on a machine with no interface (emitter, digital valve).
/datum/ai_api_sm_checker/proc/fix_click(obj/machinery/machine, goal)
	if(for_cyborg)
		return "[goal]: cyborg_move_to ([machine.x],[machine.y]), then cyborg_click on \"[target_name(machine)]\"."
	return "[goal]: ai_click target \"[target_name(machine)]\" click plain."

/// Returns the fix text for a manual valve or canister valve, which an AI cannot operate.
/datum/ai_api_sm_checker/proc/fix_hands(obj/machinery/machine, goal)
	if(for_cyborg)
		return "[goal]: cyborg_move_to ([machine.x],[machine.y]), then cyborg_interface_action on \"[machine.name]\" with action valve, or cyborg_click a manual valve."
	return "[goal]: ask crew on Engineering, or send a cyborg to ([machine.x],[machine.y]) with cyborg_move_to (a canister takes cyborg_interface_action action valve)."
