#define SNOW_COOLING_BATCHES 5
#define SNOW_DUSTING 55

/datum/weather/snow_storm
	name = "snow storm"
	desc = "Heavy snowfall blankets the ground and chills the surrounding air."
	probability = 90

	telegraph_message = span_warning("A few snowflakes drift down and dust the ground.")
	telegraph_duration = 30 SECONDS
	telegraph_overlay = "light_snow"

	weather_message = span_userdanger("The snowfall thickens and the air turns bitterly cold. Bundle up or find warmth!")
	weather_overlay = "snow_storm"
	weather_duration_lower = 1 MINUTES
	weather_duration_upper = 2.5 MINUTES

	end_duration = 30 SECONDS
	end_overlay = "light_snow"
	end_message = span_boldannounce("The wind eases. A light snow continues to fall.")

	target_trait = ZTRAIT_AWAY
	weather_flags = WEATHER_BAROMETER | WEATHER_STRICT_ALERT

	/// Cooling per full pass over the floors, in kelvin.
	var/cooling = 5
	var/minimum_temperature = T0C - 30
	var/snow_opacity = 215
	var/mutable_appearance/ground_snow
	var/list/affected_floors = list()
	var/batch = 0

/datum/weather/snow_storm/light
	name = "light snow"
	desc = "Gentle snowfall dusts the ground and cools the surrounding air."
	probability = 0
	telegraph_duration = 0
	weather_message = span_notice("Snowflakes drift gently down. The air begins to cool.")
	weather_overlay = "light_snow"
	end_message = span_notice("The last few snowflakes drift down.")
	end_duration = 10 SECONDS
	cooling = 2
	minimum_temperature = T0C - 2
	snow_opacity = 165

/datum/weather/snow_storm/New(z_levels, station_areas_only = FALSE, allow_indoors = null)
	// Only manual runs should expand snow beyond its default away-map areas.
	if(!isnull(allow_indoors))
		area_type = /area
	return ..()

/datum/weather/snow_storm/telegraph()
	. = ..()
	set_ground_snow(SNOW_DUSTING)

/datum/weather/snow_storm/start()
	if(stage != STARTUP_STAGE)
		return
	. = ..()
	set_ground_snow(snow_opacity)
	for(var/area/region as anything in impacted_areas)
		for(var/z_level in impacted_z_levels)
			for(var/turf/open/floor/tile in region.get_turfs_by_zlevel(z_level))
				affected_floors += tile

/datum/weather/snow_storm/weather_act_environment()
	// Stagger atmos updates across ticks instead of waking the entire station at once.
	for(var/index = batch + 1, index <= length(affected_floors), index += SNOW_COOLING_BATCHES)
		var/turf/open/floor/tile = affected_floors[index]
		if(!istype(tile) || !(tile.loc in impacted_areas) || !tile.air || tile.air.temperature <= minimum_temperature || !tile.air.total_moles())
			continue
		tile.take_temperature(max(-cooling, minimum_temperature - tile.air.temperature))
	batch = (batch + 1) % SNOW_COOLING_BATCHES

/datum/weather/snow_storm/wind_down()
	if(stage != MAIN_STAGE)
		return
	. = ..()
	// Falling snow eases, but the accumulated layer stays until the melt timer fires.
	affected_floors.Cut()

/datum/weather/snow_storm/end()
	if(stage == END_STAGE)
		return
	. = ..()
	affected_floors.Cut()
	// Only the ground cover persists after snowfall and cooling have stopped.
	addtimer(CALLBACK(src, PROC_REF(set_ground_snow), 0), 3 * weather_duration)

/// The floor plane keeps snow below walls and objects without replacing the underlying tiles.
/datum/weather/snow_storm/proc/set_ground_snow(opacity)
	// Overlapping storms share identical overlays. Only the last one removes its layer.
	var/static/list/counts_by_opacity = list()
	if(ground_snow?.alpha == opacity)
		return
	var/mutable_appearance/previous = ground_snow
	ground_snow = opacity ? mutable_appearance('icons/turf/snow.dmi', "snow", ABOVE_OPEN_TURF_LAYER, FLOOR_PLANE, opacity) : null
	var/list/old_counts
	var/list/new_counts
	if(previous)
		old_counts = counts_by_opacity["[previous.alpha]"]
	if(ground_snow)
		if(isnull(counts_by_opacity["[opacity]"]))
			counts_by_opacity["[opacity]"] = list()
		new_counts = counts_by_opacity["[opacity]"]
	for(var/area/region as anything in impacted_areas)
		if(previous && !--old_counts[region])
			old_counts -= region
			region.cut_overlay(previous)
		if(ground_snow && !new_counts[region]++)
			region.add_overlay(ground_snow)

/// Suppress cold alarms during snowfall, independently of lingering floor cover.
/area/proc/is_snowing()
	for(var/datum/weather/snow_storm/storm in SSweather.processing)
		if((storm.stage == MAIN_STAGE || storm.stage == WIND_DOWN_STAGE) && (src in storm.impacted_areas))
			return TRUE
	return FALSE

#undef SNOW_COOLING_BATCHES
#undef SNOW_DUSTING
