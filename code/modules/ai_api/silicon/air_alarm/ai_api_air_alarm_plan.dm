/**
 * What an air_alarm call asks for, checked. Nothing here touches the game: it only turns the model's arguments into
 * values the worker can compare with the devices' state. Every word is looked up in a list we built, never turned into a type.
 */
/datum/ai_api_air_alarm_plan
	/// The gases the chosen scrubbers must filter, as gas typepaths, or null to leave their filters alone.
	var/list/wanted_gases
	/// Wanted widenet of the scrubbers, 1 or 0, or null to leave it.
	var/wanted_widenet
	/// Wanted scrubbing mode of the scrubbers, an ATMOS_DIRECTION value, or null to leave it.
	var/wanted_scrub_mode
	/// Wanted direction of the vents, an ATMOS_DIRECTION value, or null to leave it.
	var/wanted_direction
	/// Wanted pressure checks of the vents, a mask of ATMOS_*_BOUND, or null to leave them.
	var/wanted_checks
	/// Wanted internal pressure bound of the vents, or null to leave it.
	var/wanted_internal
	/// Wanted external pressure bound of the vents, or null to leave it.
	var/wanted_external
	/// Name of the alarm mode to select, or null to leave the mode.
	var/wanted_mode
	/// The devices to change, or null for every vent and scrubber of the alarm's area.
	var/list/selected_devices
	/// The tool that checks the values, used for its boolean and number helpers.
	var/datum/ai_api_tool/checker

/datum/ai_api_air_alarm_plan/New(datum/ai_api_tool/checker)
	. = ..()
	src.checker = checker

/datum/ai_api_air_alarm_plan/Destroy()
	checker = null
	selected_devices = null
	return ..()

/// Returns TRUE if the plan asks for any change.
/datum/ai_api_air_alarm_plan/proc/has_changes()
	return !isnull(wanted_gases) || !isnull(wanted_widenet) || !isnull(wanted_scrub_mode) || !isnull(wanted_direction) \
		|| !isnull(wanted_checks) || !isnull(wanted_internal) || !isnull(wanted_external) || !isnull(wanted_mode)

/// Returns whether the plan switches vents to siphon or sets their internal pressure to 0: what pulls a supermatter chamber down without coolant.
/datum/ai_api_air_alarm_plan/proc/changes_vents_to_drain()
	return wanted_direction == ATMOS_DIRECTION_SIPHONING || (!isnull(wanted_internal) && wanted_internal == 0)

/// Returns whether the plan makes scrubbers siphon or scrub every gas.
/datum/ai_api_air_alarm_plan/proc/changes_scrubbers_to_drain()
	return wanted_scrub_mode == ATMOS_DIRECTION_SIPHONING || (islist(wanted_gases) && length(wanted_gases) >= length(get_gas_paths()))

/// Reads the arguments of the call. Returns null if they are fine, else the reason for the model.
/datum/ai_api_air_alarm_plan/proc/parse(list/input, datum/ai_api_handle_table/handles, list/area_devices)
	var/problem = parse_devices(input?["devices"], handles, area_devices)
	if(problem)
		return problem
	problem = parse_scrubbers(input?["scrubbers"])
	if(problem)
		return problem
	problem = parse_vents(input?["vents"])
	if(problem)
		return problem
	return parse_mode(input?["alarm_mode"])

/// Reads the devices argument: "all", or a list of handles of the alarm's own vents and scrubbers.
/datum/ai_api_air_alarm_plan/proc/parse_devices(value, datum/ai_api_handle_table/handles, list/area_devices)
	if(isnull(value) || value == "all")
		return null
	if(!islist(value) || !length(value) || length(value) > AI_API_AIR_ALARM_MAX_DEVICES)
		return "devices must be \"all\" or a list of 1 to [AI_API_AIR_ALARM_MAX_DEVICES] handles of this alarm's vents and scrubbers, such as \[\"#12\", \"#13\"]. The result of air_alarm without devices lists them."
	var/list/chosen = list()
	for(var/entry in value)
		var/atom/device = ai_api_looks_like_handle(entry) ? handles?.resolve(entry) : null
		if(!device || !(device in area_devices))
			return "[checker.echo_text(entry)] is not a vent or scrubber of this alarm. Use the #handles that air_alarm lists for it."
		chosen |= device
	selected_devices = chosen
	return null

/// Reads the scrubbers argument: gases, widenet and mode.
/datum/ai_api_air_alarm_plan/proc/parse_scrubbers(list/value)
	if(isnull(value))
		return null
	if(!islist(value) || !is_known_object(value, list("gases", "all_except", "widenet", "mode")))
		return "scrubbers must be an object with gases (a list of gas ids, or \"all\"), all_except (a list of gas ids), widenet (true/false) and mode (scrubbing or siphon)."
	var/problem = parse_gases(value["gases"], value["all_except"])
	if(problem)
		return problem
	if(!isnull(value["widenet"]))
		wanted_widenet = checker.parse_bool(value["widenet"])
		if(isnull(wanted_widenet))
			return "scrubbers.widenet must be true or false."
	return parse_word(value["mode"], AI_API_AIR_ALARM_SCRUB_MODES, "scrubbers.mode", "wanted_scrub_mode")

/// Reads the gases a scrubber must filter. gases is a list of ids, "all" or an object {"all_except": [...]}, and all_except is the same exception list on its own.
/datum/ai_api_air_alarm_plan/proc/parse_gases(gases, all_except)
	if(isnull(gases) && isnull(all_except))
		return null
	if(islist(gases) && !length(gases) && isnull(all_except))
		return "scrubbers.gases is empty. List gas ids, or use \"all\". Valid ids: [english_list(assoc_to_keys(get_gas_paths()))]."
	if(islist(gases) && is_known_object(gases, list("all_except")) && length(gases)) // An object, not a list of ids.
		all_except = gases["all_except"]
		gases = "all"
	if(!isnull(all_except))
		gases = "all"
	var/list/paths = get_gas_paths()
	var/list/wanted = list()
	if(gases == "all")
		wanted = assoc_to_values(paths)
	else if(islist(gases))
		var/list/found = ids_to_paths(gases, paths)
		if(!islist(found))
			return found
		wanted = found
	else
		return "scrubbers.gases must be \"all\" or a list of gas ids. Valid ids: [english_list(assoc_to_keys(paths))]."
	if(!isnull(all_except))
		var/list/excluded = ids_to_paths(all_except, paths)
		if(!islist(excluded))
			return excluded
		wanted -= excluded
	wanted_gases = wanted
	return null

/// Returns the gas typepaths of a list of gas ids, or the reason as text if one is not a gas id.
/datum/ai_api_air_alarm_plan/proc/ids_to_paths(list/ids, list/paths)
	if(!islist(ids) || length(ids) > AI_API_AIR_ALARM_MAX_GASES)
		return "A list of gas ids is needed, at most [AI_API_AIR_ALARM_MAX_GASES]. Valid ids: [english_list(assoc_to_keys(paths))]."
	var/list/found = list()
	for(var/id in ids)
		var/path = istext(id) ? paths[LOWER_TEXT(trim(id))] : null
		if(!path)
			return "[checker.echo_text(id)] is not a gas id. Valid ids: [english_list(assoc_to_keys(paths))]."
		found |= path
	return found

/// Reads the vents argument: direction, checks and the two pressure targets.
/datum/ai_api_air_alarm_plan/proc/parse_vents(list/value)
	if(isnull(value))
		return null
	if(!islist(value) || !is_known_object(value, list("direction", "checks", "internal_target", "external_target")))
		return "vents must be an object with direction (release or siphon), checks (internal, external, both or none), internal_target and external_target (kPa)."
	var/problem = parse_word(value["direction"], AI_API_AIR_ALARM_DIRECTIONS, "vents.direction", "wanted_direction")
	if(problem)
		return problem
	problem = parse_word(value["checks"], AI_API_AIR_ALARM_CHECKS, "vents.checks", "wanted_checks")
	if(problem)
		return problem
	problem = parse_pressure(value["internal_target"], "vents.internal_target", "wanted_internal")
	if(problem)
		return problem
	return parse_pressure(value["external_target"], "vents.external_target", "wanted_external")

/// Sets the plan variable named variable to what the word stands for. Returns null if the word is fine or missing, else the reason.
/datum/ai_api_air_alarm_plan/proc/parse_word(value, list/words, argument, variable)
	if(isnull(value))
		return null
	var/word = istext(value) ? LOWER_TEXT(trim(value)) : null
	if(isnull(word) || isnull(words[word]))
		return "[argument] must be one of: [english_list(assoc_to_keys(words))]."
	vars[variable] = words[word]
	return null

/// Sets the plan variable named variable to a pressure. Returns null if it is fine or missing, else the reason.
/datum/ai_api_air_alarm_plan/proc/parse_pressure(value, argument, variable)
	if(isnull(value))
		return null
	if(!isnum(value) || isnan(value) || isinf(value) || value < 0 || value > ATMOS_PUMP_MAX_PRESSURE)
		return "[argument] must be a number of kPa from 0 to [ATMOS_PUMP_MAX_PRESSURE]. For vents, internal_target 0 means emit until the pipe is empty."
	vars[variable] = value
	return null

/// Reads the alarm_mode argument. Whether the alarm has the mode is checked when it is applied.
/datum/ai_api_air_alarm_plan/proc/parse_mode(value)
	if(isnull(value))
		return null
	if(!istext(value) || !length(trim(value)) || length(value) > AI_API_AIR_ALARM_MAX_WORD)
		return "alarm_mode must be the name of one of the alarm's modes, as air_alarm lists them."
	wanted_mode = trim(value)
	return null

/// Returns the mode of the alarm that has the wanted name, or null. Modes that need the alarm emagged are not offered otherwise.
/datum/ai_api_air_alarm_plan/proc/find_mode(obj/machinery/airalarm/alarm)
	for(var/mode_path in GLOB.air_alarm_modes)
		var/datum/air_alarm_mode/mode = GLOB.air_alarm_modes[mode_path]
		if(mode.emag && !(alarm.obj_flags & EMAGGED))
			continue
		if(LOWER_TEXT(mode.name) == LOWER_TEXT(wanted_mode))
			return mode
	return null

/// Returns the names of the modes the alarm offers.
/datum/ai_api_air_alarm_plan/proc/list_mode_names(obj/machinery/airalarm/alarm)
	var/list/names = list()
	for(var/mode_path in GLOB.air_alarm_modes)
		var/datum/air_alarm_mode/mode = GLOB.air_alarm_modes[mode_path]
		if(!mode.emag || (alarm.obj_flags & EMAGGED))
			names += mode.name
	return names

/// Returns TRUE if value is an object that only has keys from allowed.
/datum/ai_api_air_alarm_plan/proc/is_known_object(list/value, list/allowed)
	for(var/key in value)
		if(!istext(key) || !(key in allowed))
			return FALSE
	return TRUE

/// Returns the gas ids and their typepaths, as an assoc list of id to path.
/datum/ai_api_air_alarm_plan/proc/get_gas_paths()
	var/list/by_id = list()
	var/list/ids = GLOB.meta_gas_info[META_GAS_ID]
	for(var/path, id in ids)
		by_id[LOWER_TEXT("[id]")] = path
	return by_id
