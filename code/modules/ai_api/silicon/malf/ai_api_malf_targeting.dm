/// Returns the machines the AI can currently see: within view of its camera eye and on a camera-visible turf.
/proc/ai_api_get_visible_machines(mob/living/silicon/ai/ai)
	var/list/machines = list()
	if(!ai.eyeobj)
		return machines
	for(var/obj/machinery/machine in view(AI_API_MALF_TARGET_RANGE, ai.eyeobj))
		if(!GLOB.cameranet.checkTurfVis(get_turf(machine)))
			continue
		machines += machine
	return machines

/// Returns the visible machine called wanted: the nearest one with that exact name, else the only one whose name contains it. Null if none.
/proc/ai_api_find_visible_machine(mob/living/silicon/ai/ai, wanted)
	var/lowered = LOWER_TEXT(wanted)
	var/obj/machinery/nearest_exact
	var/nearest_distance = INFINITY
	var/obj/machinery/partial
	var/partial_count = 0
	for(var/obj/machinery/machine as anything in ai_api_get_visible_machines(ai))
		var/machine_name = LOWER_TEXT(machine.name)
		if(machine_name == lowered)
			var/distance = get_dist(machine, ai.eyeobj)
			if(distance < nearest_distance)
				nearest_distance = distance
				nearest_exact = machine
		else if(findtext(machine_name, lowered))
			partial = machine
			partial_count++
	if(nearest_exact)
		return nearest_exact
	return partial_count == 1 ? partial : null

/// Returns the names of the visible machines, for error messages.
/proc/ai_api_get_visible_machine_names(mob/living/silicon/ai/ai)
	var/list/names = list()
	for(var/obj/machinery/machine as anything in ai_api_get_visible_machines(ai))
		names |= machine.name
	return names
