/**
 * Tells the AI when the station's stored power runs low.
 *
 * Every AI_API_POWER_WATCH_INTERVAL the AI reads the charge of the station's SMES units (a short list on the machines
 * subsystem, never the world). Below AI_API_POWER_LOW_PERCENT of the total capacity it queues one normal-priority event on the
 * front desk, and then stays quiet for AI_API_POWER_LOW_REPEAT. The event carries the rule for the supermatter: ask the crew for
 * permission first, and order the setup only after a yes.
 */

/// Absolute var paths so the AI brain file does not need editing.
/// world.time of the next SMES reading.
/datum/ai_api_brain/ai/var/next_power_check = 0
/// world.time of the last low power event, or 0 if there was none.
/datum/ai_api_brain/ai/var/last_low_power_time = 0

/// Reads the SMES units when the interval is up. Called from the brain's process.
/datum/ai_api_brain/ai/proc/tick_power_watch()
	if(world.time < next_power_check || !is_attached())
		return
	next_power_check = world.time + AI_API_POWER_WATCH_INTERVAL
	report_low_power(get_smes_percent())

/// Returns the stored charge of the station's SMES units as a percent of their total capacity, or null if the station has none.
/datum/ai_api_brain/ai/proc/get_smes_percent()
	var/charge = 0
	var/capacity = 0
	for(var/obj/machinery/power/smes/smes as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/smes))
		if(!is_station_level(smes.z))
			continue
		charge += smes.charge
		capacity += smes.capacity
	if(!capacity)
		return null
	return round(charge / capacity * AI_API_POWER_PERCENT)

/// Queues the low power event if the percent is under the threshold and none was sent lately. Returns TRUE if it queued one. A null percent means no SMES.
/datum/ai_api_brain/ai/proc/report_low_power(percent)
	if(isnull(percent) || percent >= AI_API_POWER_LOW_PERCENT)
		return FALSE
	if(last_low_power_time && world.time - last_low_power_time < AI_API_POWER_LOW_REPEAT)
		return FALSE
	last_low_power_time = world.time
	get_primary().queue_event_with_priority(AI_API_EVENT_SYSTEM, "Station power is low: the SMES units hold [percent]% of their capacity. Check the power with your tools. Starting the supermatter is the planner's call and a human must agree first: if the power will not recover, tell_planner. Never order the supermatter set up without a crew yes.", AI_API_PRIORITY_NORMAL)
	return TRUE
