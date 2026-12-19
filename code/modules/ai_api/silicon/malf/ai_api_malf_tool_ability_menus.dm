// The abilities that ask the player for a choice in a menu. The tool takes the choice as "target" instead and runs the same effect.

/// Rolls the core one tile in a direction (north, south, east or west), through the ability's own click handling.
/datum/ai_api_tool/malf/use_ability/proc/use_roll(mob/living/silicon/ai/ai, datum/action/innate/ai/ranged/core_tilt/ability, direction_name)
	var/direction = direction_name ? AI_API_MALF_ROLL_DIRECTIONS[LOWER_TEXT(direction_name)] : null
	if(!direction)
		return error("[ability.name] needs \"target\": a direction, one of [english_list(assoc_to_keys(AI_API_MALF_ROLL_DIRECTIONS))]. It crushes whatever is on the next tile.")
	var/turf/destination = get_step(ai, direction)
	if(!destination)
		return error("There is no tile to the [direction_name]. Pick another direction.")
	var/uses_before = ability.uses
	var/cooldown_before = ai.malf_cooldown
	ability.InterceptClickOn(ai, "", destination)
	return describe_outcome(ai, ability, ability.name, uses_before, cooldown_before, "to the [direction_name]")

/// Sends a fake event announcement of the named kind, as the Fake Alert menu does.
/datum/ai_api_tool/malf/use_ability/proc/use_fake_alert(mob/living/silicon/ai/ai, datum/action/innate/ai/fake_alert/ability, event_name)
	var/list/events = list()
	for(var/datum/round_event_control/event_control as anything in SSevents.control)
		if(event_control.can_malf_fake_alert)
			events[event_control.name] = event_control
	var/index = event_name ? ai_api_match_name(assoc_to_keys(events), event_name) : 0
	if(!index)
		return error("[ability.name] needs \"target\": the name of one event, not empty or ambiguous. Choose from: [ai_api_name_suggestions(assoc_to_keys(events))].")
	var/datum/round_event_control/chosen = events[assoc_to_keys(events)[index]]
	var/datum/round_event/announcement = new chosen.typepath()
	announcement.kill()
	announcement.announce(TRUE)
	ai.log_message("activated malf module [ability.name] with [chosen.name]", LOG_GAME)
	ability.adjust_uses(-1)
	if(!QDELETED(ability) && ability.uses)
		ability.start_cooldown()
	return success("Fake alert sent: [chosen.name].")
