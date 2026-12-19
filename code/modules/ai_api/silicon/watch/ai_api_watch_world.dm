// Watches about the station's state: the manifest, the supermatter, the AI's cyborgs and one atmos device.

/// Fires when someone joins or leaves the crew manifest or changes job.
/datum/ai_api_watch/manifest
	kind_name = "crew_manifest_change"
	help = "No arguments. An event when someone joins or leaves the manifest or changes job (not more than one per 10 s)."
	repeating = TRUE
	check_every = AI_API_WATCH_SLOW_TICKS
	/// Crew names to jobs at the last check.
	var/list/snapshot = list()

/datum/ai_api_watch/manifest/setup(datum/ai_api_tool/watch/tool, list/input)
	label = "manifest"
	snapshot = read_manifest()
	return null

/// Returns the manifest as an assoc list of name to job.
/datum/ai_api_watch/manifest/proc/read_manifest()
	var/list/jobs = list()
	for(var/datum/record/crew/person_record as anything in GLOB.manifest.general)
		jobs[person_record.name] = person_record.rank
	return jobs

/datum/ai_api_watch/manifest/check()
	var/list/current = read_manifest()
	var/datum/ai_api_brain/silicon/brain = get_brain()
	var/list/changes = list()
	for(var/name in current)
		var/who = brain.escape_untrusted_text(name, AI_API_WATCH_MAX_NAME_LENGTH)
		if(isnull(snapshot[name]))
			changes += "[who] joined as [brain.escape_untrusted_text(current[name], AI_API_WATCH_MAX_NAME_LENGTH)]"
		else if(snapshot[name] != current[name])
			changes += "[who] changed job from [brain.escape_untrusted_text(snapshot[name], AI_API_WATCH_MAX_NAME_LENGTH)] to [brain.escape_untrusted_text(current[name], AI_API_WATCH_MAX_NAME_LENGTH)]"
	for(var/name in snapshot)
		if(isnull(current[name]))
			changes += "[brain.escape_untrusted_text(name, AI_API_WATCH_MAX_NAME_LENGTH)] left the manifest"
	snapshot = current
	if(length(changes))
		fire("[english_list(changes.Copy(1, min(length(changes), AI_API_WATCH_MAX_REPORTED) + 1))].")

/// Fires once when a supermatter reading crosses a limit. Reads the crystal as supermatter_status does.
/datum/ai_api_watch/supermatter
	kind_name = "supermatter_threshold"
	help = "area = part of the crystal's area name (optional); metric = integrity (default, % below, default 80), temperature (K above) or power (above); threshold needed for those; above flips it."
	check_every = AI_API_WATCH_THRESHOLD_TICKS
	/// What is read: one of AI_API_WATCH_SM_METRICS.
	var/metric = "integrity"
	/// The limit.
	var/threshold
	/// TRUE to fire above the limit, FALSE below it.
	var/above = FALSE

/datum/ai_api_watch/supermatter/setup(datum/ai_api_tool/watch/tool, list/input)
	var/crystal_area = tool.get_text_arg(input, "area", AI_API_WATCH_MAX_TARGET_LENGTH)
	var/obj/machinery/power/supermatter_crystal/crystal = find_crystal(crystal_area)
	if(!crystal)
		return "No supermatter crystal [crystal_area ? "matches that area" : "is available"][isAI(get_viewer()) ? "" : " in your view"]."
	if(!isnull(input["metric"]))
		metric = tool.get_choice_arg(input, "metric", AI_API_WATCH_SM_METRICS)
		if(!metric)
			return "metric must be one of [english_list(AI_API_WATCH_SM_METRICS)]."
	above = tool.get_bool_arg(input, "above", metric != "integrity")
	if(isnull(above))
		return tool.describe_bool_arg_problem(input, "above")
	if(isnull(input["threshold"]) && metric != "integrity")
		return "metric [metric] needs a threshold."
	threshold = isnull(input["threshold"]) ? AI_API_WATCH_DEFAULT_INTEGRITY : tool.get_number_arg(input, "threshold", 0, AI_API_WATCH_MAX_THRESHOLD)
	if(isnull(threshold))
		return tool.describe_number_arg_problem(input, "threshold", 0, AI_API_WATCH_MAX_THRESHOLD)
	label = "[get_brain().escape_untrusted_text(get_area_name(crystal, TRUE), AI_API_WATCH_MAX_NAME_LENGTH)] [metric]"
	set_target(crystal)
	if(evaluate())
		return "That is already true: [evaluate()]"
	return null

/// Returns the first crystal the brain may read whose area name contains the text, or null. The AI reads any on the station through the monitor, a cyborg those in view.
/datum/ai_api_watch/supermatter/proc/find_crystal(area_text)
	var/mob/living/silicon/viewer = get_viewer()
	for(var/obj/machinery/power/supermatter_crystal/crystal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/supermatter_crystal))
		if(!crystal.include_in_cims || !isturf(crystal.loc))
			continue
		if(area_text && !findtext(LOWER_TEXT(get_area_name(crystal, TRUE)), LOWER_TEXT(area_text)))
			continue
		if(isAI(viewer) ? (is_station_level(crystal.z) || is_mining_level(crystal.z)) : (crystal in view(AI_API_CYBORG_SIGHT_RANGE, viewer)))
			return crystal
	return null

/// Returns the sentence to fire if the reading is past the limit, or null.
/datum/ai_api_watch/supermatter/proc/evaluate()
	var/obj/machinery/power/supermatter_crystal/crystal = target
	if(QDELETED(crystal))
		return null
	var/value
	if(metric == "integrity")
		value = round(crystal.get_integrity_percent(), 0.1)
	else
		var/list/data = crystal.sm_ui_data()
		value = round(metric == "temperature" ? data["gas_temperature"] : data["internal_energy_coefficient"], 0.1)
	if(above ? value <= threshold : value >= threshold)
		return null
	return "[metric] is [value][metric == "integrity" ? "%" : (metric == "temperature" ? " K" : "")], [above ? "above" : "below"] [threshold]."

/datum/ai_api_watch/supermatter/check()
	var/report = evaluate()
	if(report)
		fire("[label]: [report]")

/// Fires when one of the AI's cyborgs takes damage or falls under a health percentage.
/datum/ai_api_watch/borg_damaged
	kind_name = "borg_damaged"
	help = "threshold = health % to warn under (default 50). An event when one of your cyborgs loses health (not more than one per 10 s). AI only."
	repeating = TRUE
	check_every = AI_API_WATCH_QUICK_TICKS
	/// The health percentage under which the event says so.
	var/threshold = AI_API_WATCH_DEFAULT_BORG_HEALTH
	/// Health percentage of each cyborg at the last check, by reference text.
	var/list/last_health = list()

/datum/ai_api_watch/borg_damaged/setup(datum/ai_api_tool/watch/tool, list/input)
	if(!isAI(get_viewer()))
		return "Only the AI has cyborgs to watch."
	if(!isnull(input["threshold"]))
		threshold = tool.get_number_arg(input, "threshold", 1, 100)
		if(isnull(threshold))
			return tool.describe_number_arg_problem(input, "threshold", 1, 100)
	label = "your cyborgs"
	read_health()
	return null

/// Returns the health percentages of the AI's cyborgs, by reference text.
/datum/ai_api_watch/borg_damaged/proc/read_health()
	var/mob/living/silicon/ai/ai = get_viewer()
	var/list/health_by_borg = list()
	for(var/mob/living/silicon/robot/borg as anything in ai.connected_robots)
		health_by_borg[REF(borg)] = borg.maxHealth ? round(100 * borg.health / borg.maxHealth) : 0
	return health_by_borg

/datum/ai_api_watch/borg_damaged/check()
	var/mob/living/silicon/ai/ai = get_viewer()
	var/list/current = read_health()
	var/list/reports = list()
	for(var/mob/living/silicon/robot/borg as anything in ai.connected_robots)
		var/key = REF(borg)
		var/before = isnull(last_health[key]) ? 100 : last_health[key]
		if(current[key] < before && length(reports) < AI_API_WATCH_MAX_REPORTED)
			reports += "[name_of(borg)] health [before]% to [current[key]]%[current[key] < threshold && before >= threshold ? " (below [threshold]%)" : ""] in [place_of(borg)]"
	last_health = current
	if(length(reports))
		fire(reports.Join("; "))

/// Fires when a pump, valve, filter or canister changes: on or off, its setting or its valve.
/datum/ai_api_watch/device_state
	kind_name = "canister_or_pump_state"
	help = "target = the #handle of a pump, valve, filter or canister. An event when it turns on or off or its setting or valve changes (not more than one per 10 s)."
	repeating = TRUE
	check_every = AI_API_WATCH_QUICK_TICKS
	/// Reads the settings of atmos devices as pipe_trace does.
	var/datum/ai_api_tool/awareness/engineering/pipe_trace/network/reader
	/// The state at the last check.
	var/last_state

/datum/ai_api_watch/device_state/Destroy()
	QDEL_NULL(reader)
	return ..()

/datum/ai_api_watch/device_state/setup(datum/ai_api_tool/watch/tool, list/input)
	var/query = tool.get_text_arg(input, "target", AI_API_WATCH_MAX_TARGET_LENGTH)
	if(!query)
		return tool.describe_text_arg_problem(input, "target", AI_API_WATCH_MAX_TARGET_LENGTH)
	if(!ai_api_looks_like_handle(query))
		return "[tool.echo_text(query)] is not a handle. Give the #handle of the device."
	var/found = tool.lookup_handle(get_viewer(), query)
	if(istext(found))
		return found
	if(!istype(found, /obj/machinery/atmospherics/components) && !istype(found, /obj/machinery/portable_atmospherics/canister))
		return "[tool.echo_text(query)] is not a pump, valve, filter or canister."
	reader = new
	set_target(found)
	label = name_of(found)
	last_state = read_state()
	return null

/// Returns the device's settings as text.
/datum/ai_api_watch/device_state/proc/read_state()
	if(istype(target, /obj/machinery/portable_atmospherics/canister))
		var/obj/machinery/portable_atmospherics/canister/can = target
		return "valve [can.valve_open ? "OPEN" : "closed"], release [round(can.release_pressure)] kPa"
	return reader.describe_state(target)

/datum/ai_api_watch/device_state/check()
	var/state = read_state()
	if(state == last_state)
		return
	var/before = last_state
	last_state = state
	fire("[label] changed: [before] to [state].")
