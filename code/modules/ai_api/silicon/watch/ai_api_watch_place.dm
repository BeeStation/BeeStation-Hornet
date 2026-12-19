// Watches about a place: who enters it, its air and its power.

/// Base of the watches that listen to the areas of one name. Areas that share a name are one place.
/datum/ai_api_watch/place
	/// The areas, all of one name.
	var/list/area/areas = list()

/// Finds the areas the input names. Returns null on success, or error text.
/datum/ai_api_watch/place/proc/pick_areas(datum/ai_api_tool/watch/tool, list/input)
	var/query = tool.get_text_arg(input, "area", AI_API_WATCH_MAX_TARGET_LENGTH)
	if(!query)
		return tool.describe_text_arg_problem(input, "area", AI_API_WATCH_MAX_TARGET_LENGTH)
	var/found = find_areas(tool, query)
	if(istext(found))
		return found
	areas = found
	var/area/first = areas[1]
	label = get_brain().escape_untrusted_text(first.name, AI_API_WATCH_MAX_NAME_LENGTH)
	return null

/datum/ai_api_watch/place/teardown()
	areas = list()
	return ..()

/// Base of the watches that fire when a creature enters an area.
/datum/ai_api_watch/place/entry
	repeating = TRUE

/// Starts listening to the areas.
/datum/ai_api_watch/place/entry/proc/listen()
	for(var/area/each_area as anything in areas)
		RegisterSignal(each_area, COMSIG_AREA_ENTERED, PROC_REF(on_entered))

/datum/ai_api_watch/place/entry/teardown()
	for(var/area/each_area as anything in areas)
		UnregisterSignal(each_area, COMSIG_AREA_ENTERED)
	return ..()

/// Called when anything enters one of the areas. A kind overrides it.
/datum/ai_api_watch/place/entry/proc/on_entered(datum/source, atom/movable/arrived, area/old_area)
	SIGNAL_HANDLER
	return

/// Fires urgently, once, when a named person enters an area.
/datum/ai_api_watch/place/entry/enter
	kind_name = "enter"
	repeating = FALSE
	urgent = TRUE
	help = "target = a person's name or #handle; area = area name. One urgent event the moment they enter it. Use it to time a lure."

/datum/ai_api_watch/place/entry/enter/setup(datum/ai_api_tool/watch/tool, list/input)
	var/query = tool.get_text_arg(input, "target", AI_API_WATCH_MAX_TARGET_LENGTH)
	if(!query)
		return tool.describe_text_arg_problem(input, "target", AI_API_WATCH_MAX_TARGET_LENGTH)
	var/found = find_person(tool, query)
	if(istext(found))
		return found
	var/problem = pick_areas(tool, input)
	if(problem)
		return problem
	if(get_area(found) in areas)
		return "[label_for(query, found)] is in [label] already."
	label = "[label_for(query, found)] in [label]"
	set_target(found)
	listen()
	return null

/datum/ai_api_watch/place/entry/enter/on_entered(datum/source, atom/movable/arrived, area/old_area)
	SIGNAL_HANDLER
	if(arrived != target)
		return
	fire("[name_of(target)] entered [get_area_name(source, TRUE)] ([ai_api_coord_text(target)]).")

/// Fires when anyone enters an area.
/datum/ai_api_watch/place/entry/area_entered
	kind_name = "area_entered"
	help = "area = area name; except_silicons = ignore silicons. An event when someone you can see enters it (not more than one per 10 s). Use it on your own core for intruder alerts."
	/// TRUE to ignore silicons.
	var/except_silicons = FALSE

/datum/ai_api_watch/place/entry/area_entered/setup(datum/ai_api_tool/watch/tool, list/input)
	except_silicons = tool.get_bool_arg(input, "except_silicons", FALSE)
	if(isnull(except_silicons))
		return tool.describe_bool_arg_problem(input, "except_silicons")
	var/problem = pick_areas(tool, input)
	if(problem)
		return problem
	listen()
	return null

/datum/ai_api_watch/place/entry/area_entered/on_entered(datum/source, atom/movable/arrived, area/old_area)
	SIGNAL_HANDLER
	if(!isliving(arrived) || arrived == get_viewer() || (except_silicons && issilicon(arrived)))
		return
	var/mob/living/visitor = arrived
	if(!can_locate(visitor) && !(get_area(get_viewer()) in areas)) // Whoever walks into the body's own area is noticed.
		return
	fire("[name_of(visitor)] entered [label] ([ai_api_coord_text(visitor)]).")

/// Base of the watches that read a machine of an area on the shared timer.
/datum/ai_api_watch/place/reading
	check_every = AI_API_WATCH_SLOW_TICKS

/// Fires once when the pressure or a gas share of an area crosses a limit, read through its air alarm as a player AI would.
/datum/ai_api_watch/place/reading/air
	kind_name = "area_air"
	check_every = AI_API_WATCH_THRESHOLD_TICKS
	help = "area = area name; threshold = kPa (default 80) or, with gas, percent (default 5); above = fire when over (default for gas); gas = a gas to watch. Needs a working air alarm."
	/// The air alarm that is read.
	var/obj/machinery/airalarm/alarm
	/// Path of the gas watched, or null to watch pressure.
	var/gas_path
	/// The limit.
	var/threshold
	/// TRUE to fire above the limit, FALSE below it.
	var/above = FALSE

/datum/ai_api_watch/place/reading/air/setup(datum/ai_api_tool/watch/tool, list/input)
	var/problem = pick_areas(tool, input)
	if(problem)
		return problem
	for(var/area/each_area as anything in areas)
		alarm = locate(/obj/machinery/airalarm) in each_area
		if(alarm)
			break
	if(!alarm)
		return "[label] has no air alarm, which is how you read its air."
	var/gas_id = tool.get_choice_arg(input, "gas", AI_API_WATCH_GASES)
	if(!isnull(input["gas"]) && !gas_id)
		return "gas must be one of [english_list(AI_API_WATCH_GASES)]."
	gas_path = gas_id ? gas_id2path(gas_id) : null
	above = tool.get_bool_arg(input, "above", !!gas_path)
	if(isnull(above))
		return tool.describe_bool_arg_problem(input, "above")
	threshold = isnull(input["threshold"]) ? (gas_path ? AI_API_WATCH_DEFAULT_GAS_PERCENT : AI_API_WATCH_DEFAULT_PRESSURE) : tool.get_number_arg(input, "threshold", 0, AI_API_WATCH_MAX_THRESHOLD)
	if(isnull(threshold))
		return tool.describe_number_arg_problem(input, "threshold", 0, AI_API_WATCH_MAX_THRESHOLD)
	label = "[label] [gas_id || "pressure"]"
	set_target(alarm)
	if(evaluate())
		return "That is already true: [evaluate()]"
	return null

/// Returns what the air alarm reads, as a number: pressure in kPa, or the gas share in percent. Null if the alarm cannot read.
/datum/ai_api_watch/place/reading/air/proc/read_value()
	if(QDELETED(alarm) || alarm.machine_stat)
		return null
	var/datum/gas_mixture/air = alarm.get_enviroment()
	if(!air)
		return null
	if(!gas_path)
		return round(air.return_pressure(), 0.1)
	var/total_moles = air.total_moles()
	return total_moles ? round(100 * air.moles[gas_path] / total_moles, 0.1) : 0

/// Returns the sentence to fire if the value is past the limit, or null.
/datum/ai_api_watch/place/reading/air/proc/evaluate()
	var/value = read_value()
	if(isnull(value) || (above ? value <= threshold : value >= threshold))
		return null
	return "air is [value][gas_path ? "%" : " kPa"], [above ? "above" : "below"] [threshold]."

/datum/ai_api_watch/place/reading/air/check()
	var/report = evaluate()
	if(report)
		fire("[label]: [report]")

/// Fires once when the area's APC loses power, or its cell falls below a charge.
/datum/ai_api_watch/place/reading/apc
	kind_name = "apc_power"
	help = "area = area name; threshold = cell charge % (optional). One event when the area loses power or its lights go out, or the cell falls below it."
	/// The charge percentage to fire below, or null to wait for the power to go out.
	var/threshold

/datum/ai_api_watch/place/reading/apc/setup(datum/ai_api_tool/watch/tool, list/input)
	var/problem = pick_areas(tool, input)
	if(problem)
		return problem
	var/area/watched = areas[1]
	if(!watched.apc)
		return "[label] has no APC."
	if(!isnull(input["threshold"]))
		threshold = tool.get_number_arg(input, "threshold", 0, 100)
		if(isnull(threshold))
			return tool.describe_number_arg_problem(input, "threshold", 0, 100)
	if(evaluate())
		return "That is already true: [evaluate()]"
	set_target(watched.apc)
	RegisterSignal(watched, COMSIG_AREA_POWER_CHANGE, PROC_REF(on_power_change))
	return null

/datum/ai_api_watch/place/reading/apc/teardown()
	if(length(areas))
		UnregisterSignal(areas[1], COMSIG_AREA_POWER_CHANGE)
	return ..()

/datum/ai_api_watch/place/reading/apc/proc/on_power_change(datum/source)
	SIGNAL_HANDLER
	check()

/// Returns the sentence to fire if the area is dark or the cell is low, or null.
/datum/ai_api_watch/place/reading/apc/proc/evaluate()
	var/area/watched = areas[1]
	var/obj/machinery/power/apc/apc = watched.apc
	if(!apc || !watched.powered(AREA_USAGE_EQUIP))
		return "the area has lost power."
	if(!watched.powered(AREA_USAGE_LIGHT))
		return "the lights have gone out."
	var/charge = apc.cell ? round(apc.cell.percent()) : 0
	if(!isnull(threshold) && charge < threshold)
		return "the APC cell is at [charge]%, below [threshold]%."
	return null

/datum/ai_api_watch/place/reading/apc/check()
	var/report = evaluate()
	if(report)
		fire("[label]: [report]")
