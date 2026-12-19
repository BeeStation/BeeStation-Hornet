/**
 * The job that follows gas let out of a pipe: the cyborg is given "clear the gas" and the game closes it when the air is safe.
 *
 * The check is the air alarm's own: the same pressure, temperature and gas limits (datum/tlv).
 */
/// Returns the air limits as the air alarm sets them, by name: pressure, temperature and each gas. Built once.
/proc/ai_api_gas_limits()
	var/static/list/limits
	if(limits)
		return limits
	limits = list("pressure" = new /datum/tlv/pressure, "temperature" = new /datum/tlv/temperature)
	var/list/cached_gas_info = GLOB.meta_gas_info
	for(var/datum/gas/gas_path as anything in cached_gas_info[META_GAS_ID])
		if(ispath(gas_path, /datum/gas/oxygen))
			limits[gas_path] = new /datum/tlv/oxygen
		else if(ispath(gas_path, /datum/gas/carbon_dioxide))
			limits[gas_path] = new /datum/tlv/carbon_dioxide
		else if(cached_gas_info[META_GAS_DANGER][gas_path])
			limits[gas_path] = new /datum/tlv/dangerous
		else
			limits[gas_path] = new /datum/tlv/no_checks
	return limits

/// Returns "N kPa, gases a, b" for a tile whose air is outside the air alarm's limits, or null when the air is safe.
/proc/ai_api_tile_air_problem(turf/tile)
	var/datum/gas_mixture/air = tile.return_air()
	if(!air)
		return "no air"
	var/list/limits = ai_api_gas_limits()
	var/pressure = air.return_pressure()
	var/list/bad_gases = list()
	var/total_moles = air.total_moles()
	var/list/cached_gas_name = GAS_META[META_GAS_NAME]
	var/datum/tlv/pressure_limit = limits["pressure"]
	var/datum/tlv/temperature_limit = limits["temperature"]
	var/bad = pressure_limit.check_value(pressure) || temperature_limit.check_value(air.return_temperature())
	for(var/gas_path, moles in air.moles)
		var/datum/tlv/limit = limits[gas_path]
		if(total_moles && limit?.check_value(pressure * moles / total_moles))
			bad_gases += cached_gas_name[gas_path]
			bad = TRUE
	if(!bad)
		return null
	return "[round(pressure, AI_API_PIPE_DEVICE_PRESSURE_ROUND)] kPa, [length(bad_gases) ? "gases [english_list(bad_gases)]" : "no harmful gas"]"

/// Returns the first problem the tiles have as "(x,y): reading", or null when all of them are clear.
/proc/ai_api_tiles_air_problem(list/turf/tiles)
	for(var/turf/tile as anything in tiles)
		var/problem = ai_api_tile_air_problem(tile)
		if(problem)
			return "([tile.x],[tile.y]): [problem]"
	return null

/// The test of the gas job: TRUE when the air is clear, else the gas check line the pings repeat.
/proc/ai_api_gas_job_test(list/turf/tiles)
	var/problem = ai_api_tiles_air_problem(tiles)
	return problem ? "Gas check [problem]: not clear yet." : TRUE

/// Opens the clear-the-gas job on the cyborg's brain for the tiles. Returns the job, or null if the brain has no room for it.
/proc/ai_api_start_gas_job(mob/living/silicon/robot/borg, list/turf/tiles)
	var/turf/first = tiles[1]
	var/place = "([first.x],[first.y])"
	return ai_api_open_job_with_check(borg.ai_api_brain, \
		"Clear the gas at [place]: bring a portable scrubber, turn it on, wait until the air is safe, then take down the holofans and return the scrubber", \
		"The air at [place] passes the air alarm limits", \
		CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(ai_api_gas_job_test), tiles.Copy()), \
		AI_API_GAS_JOB_CHECK_SECONDS, \
		"Air at [place] is clear: take down the holofans and return the scrubber.")
