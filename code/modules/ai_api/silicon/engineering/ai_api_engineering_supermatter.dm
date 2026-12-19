/**
 * Reads what the supermatter monitor (NT CIMS) shows: integrity, power, temperature, gases and delamination.
 *
 * The figures come from the crystal's own monitor data (sm_ui_data) and status (get_status), so they match the program.
 * The monitor's coverage is the station and mining levels, and crystals that opt in to it. A cyborg has no monitor link
 * and only reads a crystal it can see.
 * Each brain has its own tool instance, so the trend is per brain.
 */
/datum/ai_api_tool/awareness/engineering/supermatter_status
	name = "supermatter_status"
	description = "Read the supermatter monitor: integrity, power, temperature, damage limit, pressure, gas shares, delamination, trend. Several crystals: a line each; name (part of area name) gives one in full."
	/// Whether only crystals in the viewer's sight can be read. The cyborg's tool sets it.
	var/requires_sight = FALSE
	/// Last reading of each crystal, as an assoc list of the crystal's ref text to list(integrity, power, temperature, world.time).
	var/list/last_readings = list()

/datum/ai_api_tool/awareness/engineering/supermatter_status/build_input_schema()
	return make_schema(list("name" = text_property("Part of the crystal's area name.", AI_API_AWARE_MAX_QUERY_LENGTH)))

/datum/ai_api_tool/awareness/engineering/supermatter_status/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/viewer = get_ready_viewer(brain)
	if(istype(viewer, /datum/ai_api_tool_result))
		return viewer
	var/list/crystals = get_crystals(viewer)
	if(!length(crystals))
		return error(requires_sight ? "No supermatter crystal is in your view. Go to the crystal's room and try again." : "The supermatter monitor shows no crystals: none exists on the station, or none is linked to the monitor.")
	var/query = get_text_arg(input, "name", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(query)
		crystals = filter_crystals(crystals, query)
		if(!length(crystals))
			return error("No crystal matches \"[query]\". Call again without name to list them.")
	if(length(crystals) == 1 || (query && length(crystals) <= AI_API_ENG_MAX_CRYSTALS))
		return success(describe_all(crystals))
	return success(summarise_all(crystals))

/// Returns the crystals this viewer can read, as an assoc list of label to crystal. The label is the crystal's area, made unique.
/datum/ai_api_tool/awareness/engineering/supermatter_status/proc/get_crystals(mob/living/silicon/viewer)
	var/list/in_sight
	if(requires_sight)
		in_sight = list()
		var/list/labelled = get_named_view(viewer)
		for(var/label in labelled)
			in_sight[labelled[label]] = TRUE
	var/list/crystals = list()
	for(var/obj/machinery/power/supermatter_crystal/crystal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/supermatter_crystal))
		if(!crystal.include_in_cims || !isturf(crystal.loc))
			continue
		if(requires_sight ? !in_sight[crystal] : !(is_station_level(crystal.z) || is_mining_level(crystal.z)))
			continue
		var/label = "Crystal in [get_area_name(crystal, TRUE) || "unknown area"]"
		var/suffix = 1
		var/unique = label
		while(crystals[unique])
			unique = "[label] ([++suffix])"
		crystals[unique] = crystal
	return crystals

/// Returns the crystals the query names: those whose label contains it, else those in or near the area it names, else the only crystal there is.
/datum/ai_api_tool/awareness/engineering/supermatter_status/proc/filter_crystals(list/crystals, query)
	var/list/matching = list()
	var/query_key = ai_api_name_key(query)
	for(var/label in crystals)
		if(findtext(ai_api_name_key(label), query_key))
			matching[label] = crystals[label]
	if(length(matching))
		return matching
	matching = filter_crystals_by_area(crystals, query)
	if(!length(matching) && length(crystals) == 1)
		return crystals
	return matching

/// Returns the crystals in the area the query names, else the crystals within a set range of it, else none.
/datum/ai_api_tool/awareness/engineering/supermatter_status/proc/filter_crystals_by_area(list/crystals, query)
	var/list/named_areas = ai_api_find_areas(query)
	var/list/inside = list()
	var/list/near = list()
	for(var/label in crystals)
		var/obj/machinery/power/supermatter_crystal/crystal = crystals[label]
		if(get_area(crystal) in named_areas)
			inside[label] = crystal
			continue
		var/turf/crystal_turf = get_turf(crystal)
		var/turf/area_turf = crystal_turf ? ai_api_area_turf(query, crystal_turf) : null
		if(area_turf && get_dist(area_turf, crystal_turf) <= AI_API_NAME_AREA_CRYSTAL_RANGE)
			near[label] = crystal
	return length(inside) ? inside : near

/// Returns the full reading of each crystal.
/datum/ai_api_tool/awareness/engineering/supermatter_status/proc/describe_all(list/crystals)
	var/list/blocks = list()
	for(var/label in crystals)
		blocks += describe_crystal(label, crystals[label])
	return blocks.Join("\n")

/// Returns one line of each crystal, for the list of several.
/datum/ai_api_tool/awareness/engineering/supermatter_status/proc/summarise_all(list/crystals)
	var/list/lines = list("[length(crystals)] crystals. Give name for the full reading of one:")
	for(var/label in crystals)
		var/obj/machinery/power/supermatter_crystal/crystal = crystals[label]
		lines += "[label]: [status_text(crystal.get_status())], integrity [round(crystal.get_integrity_percent(), AI_API_ENG_ROUND)]%"
	return lines.Join("\n")

/// Returns the full reading of one crystal, from the same data the monitor program shows.
/datum/ai_api_tool/awareness/engineering/supermatter_status/proc/describe_crystal(label, obj/machinery/power/supermatter_crystal/crystal)
	var/list/data = crystal.sm_ui_data()
	var/status = crystal.get_status()
	var/integrity = round(data["integrity"], AI_API_ENG_ROUND)
	var/temperature = round(data["gas_temperature"], AI_API_ENG_ROUND)
	var/list/lines = list("[label]: [status_text(status)]. Delaminating: [status == SUPERMATTER_DELAMINATING ? "YES" : "no"].")
	lines += "Integrity [integrity]%. Internal power [round(data["internal_energy_coefficient"], 0.01)] [data["internal_energy_unit"]]. Gas temperature [temperature] K, damage limit [round(data["temp_limit"], AI_API_ENG_ROUND)] K."
	lines += "Chamber pressure [round(get_chamber_pressure(crystal), AI_API_ENG_ROUND)] kPa, [round(data["gas_total_moles"], AI_API_ENG_ROUND)] mol absorbed. Gas: [describe_gas_shares(data["gas_composition"])]."
	var/factors = describe_damage_factors(data["integrity_factors"])
	if(factors)
		lines += "Biggest integrity losses: [factors]."
	lines += describe_trend(crystal, data["integrity"], data["internal_energy"], data["gas_temperature"])
	return lines.Join("\n")

/// Returns the pressure of the air around the crystal, 0 if it has none.
/datum/ai_api_tool/awareness/engineering/supermatter_status/proc/get_chamber_pressure(obj/machinery/power/supermatter_crystal/crystal)
	var/datum/gas_mixture/air = crystal.loc?.return_air()
	return air ? air.return_pressure() : 0

/// Returns the word the monitor program's status icon stands for.
/datum/ai_api_tool/awareness/engineering/supermatter_status/proc/status_text(status)
	switch(status)
		if(SUPERMATTER_INACTIVE)
			return "inactive"
		if(SUPERMATTER_NORMAL)
			return "normal"
		if(SUPERMATTER_NOTIFY)
			return "gas near the temperature limit"
		if(SUPERMATTER_WARNING)
			return "WARNING, integrity falling"
		if(SUPERMATTER_DANGER)
			return "DANGER, integrity low"
		if(SUPERMATTER_EMERGENCY)
			return "EMERGENCY, integrity critical"
		if(SUPERMATTER_DELAMINATING)
			return "DELAMINATING"
	return "sensor error"

/// Returns the shares of the gases in the crystal's chamber (a list of gas path to fraction 0 to 1) as text, largest first.
/datum/ai_api_tool/awareness/engineering/supermatter_status/proc/describe_gas_shares(list/composition)
	var/list/shares = list()
	for(var/gas_path, fraction in composition)
		if(fraction >= AI_API_ENG_MIN_GAS_FRACTION)
			shares[gas_path] = fraction
	if(!length(shares))
		return "none"
	shares = sortTim(shares, GLOBAL_PROC_REF(cmp_numeric_dsc), TRUE)
	var/list/cached_gas_name = GAS_META[META_GAS_NAME]
	var/list/texts = list()
	for(var/gas_path in shares)
		if(length(texts) >= AI_API_ENG_MAX_GASES)
			break
		texts += "[cached_gas_name[gas_path]] [round(shares[gas_path] * 100, AI_API_ENG_ROUND)]%"
	return texts.Join(", ")

/// Returns the largest of the integrity loss factors as text, or null if there are none. Each factor is list("name", "amount") with a negative amount.
/datum/ai_api_tool/awareness/engineering/supermatter_status/proc/describe_damage_factors(list/factors)
	var/list/by_loss = list()
	for(var/list/factor as anything in factors)
		by_loss["[factor["name"]]"] = -factor["amount"]
	if(!length(by_loss))
		return null
	by_loss = sortTim(by_loss, GLOBAL_PROC_REF(cmp_numeric_dsc), TRUE)
	var/list/texts = list()
	for(var/factor_name in by_loss)
		if(length(texts) >= AI_API_ENG_MAX_DAMAGE_FACTORS)
			break
		texts += "[factor_name] [round(by_loss[factor_name], AI_API_ENG_ROUND)]"
	return texts.Join(", ")

/// Returns the line comparing the readings with the last call for this crystal, and remembers these readings.
/datum/ai_api_tool/awareness/engineering/supermatter_status/proc/describe_trend(obj/machinery/power/supermatter_crystal/crystal, integrity, power, temperature)
	var/key = REF(crystal)
	var/list/last = last_readings[key]
	last_readings[key] = list(integrity, power, temperature, world.time)
	if(!last)
		return "Trend: first reading, nothing to compare yet."
	var/elapsed = DisplayTimeText(max(world.time - last[4], 1))
	return "Trend over the last [elapsed]: integrity [trend_word(last[1], integrity, AI_API_ENG_STEADY_INTEGRITY)], power [trend_word(last[2], power, abs(last[2]) * AI_API_ENG_STEADY_PERCENT / 100)], temperature [trend_word(last[3], temperature, abs(last[3]) * AI_API_ENG_STEADY_PERCENT / 100)]."

/// Returns "steady", "rising" or "falling" by how far the value moved from the old one, steady within the band.
/datum/ai_api_tool/awareness/engineering/supermatter_status/proc/trend_word(old, current, band)
	var/change = current - old
	if(abs(change) <= band)
		return "steady"
	return change > 0 ? "rising" : "falling"
