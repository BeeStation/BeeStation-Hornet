/**
 * What a click can visibly change on a machine, taken before the click and compared after it.
 *
 * Looks at the machine's name, look (icon state), whether it blocks the way, a short list of on/off and level
 * variables, and whether the area's fire alarm is on. Not every machine shows its effect this way, so an empty
 * comparison means "nothing visible", not "nothing happened".
 */
/datum/ai_api_click_snapshot
	/// Variables read from the machine. Every machine lacking one is skipped.
	var/static/list/watched_vars = list(
		"on", "active", "open", "locked", "operating", "powered", "welded", "lethal", "lights", "emergency",
		"equipment", "lighting", "environ",
	)
	/// The watched variables that hold a level, not an on/off state.
	var/static/list/level_vars = list("equipment", "lighting", "environ")
	/// The machine's name.
	var/machine_name
	/// The machine's look.
	var/icon_state
	/// TRUE if the machine blocked the way.
	var/density
	/// TRUE if the machine's area had a fire alarm on.
	var/area_fire
	/// TRUE if the machine was already busy switching (a valve turns for a second).
	var/was_switching
	/// The watched values, as an assoc list of variable name to value.
	var/list/values = list()

/datum/ai_api_click_snapshot/New(obj/machinery/target)
	. = ..()
	machine_name = target.name
	icon_state = target.icon_state
	density = target.density
	var/area/target_area = get_area(target)
	area_fire = target_area?.fire
	was_switching = get_switching(target)
	for(var/variable in watched_vars)
		if(variable in target.vars)
			values[variable] = target.vars[variable]

/// Returns TRUE if the machine is part-way through a delayed change.
/datum/ai_api_click_snapshot/proc/get_switching(obj/machinery/target)
	return ("switching" in target.vars) && target.vars["switching"]

/// Returns the text for a changed value, short and never longer than the cap.
/datum/ai_api_click_snapshot/proc/describe_value(variable, value)
	if(isnum(value) && !(variable in level_vars))
		return value ? "on" : "off"
	if(isnum(value))
		return "[value]"
	if(istext(value))
		return copytext(strip_html_simple(value, AI_API_CLICK_MAX_VALUE_LENGTH), 1, AI_API_CLICK_MAX_VALUE_LENGTH + 1)
	return value ? "set" : "unset"

/// Returns a list of short texts about what is different on the machine now. Empty if nothing visible changed.
/datum/ai_api_click_snapshot/proc/describe_changes(obj/machinery/target)
	var/list/changes = list()
	if(target.name != machine_name)
		changes += "it is now called \"[strip_html_simple(target.name, AI_API_CLICK_MAX_VALUE_LENGTH)]\""
	if(target.icon_state != icon_state)
		changes += "its look changed"
	if(target.density != density)
		changes += target.density ? "it now blocks the way" : "it no longer blocks the way"
	var/area/target_area = get_area(target)
	if(target_area && !!target_area.fire != !!area_fire)
		changes += "the fire alarm in [target_area.name] is now [target_area.fire ? "on" : "off"]"
	for(var/variable in values)
		if(!(variable in target.vars) || target.vars[variable] == values[variable])
			continue
		changes += "[variable] went from [describe_value(variable, values[variable])] to [describe_value(variable, target.vars[variable])]"
	return changes

/// Returns TRUE if the machine started a delayed change the click will finish later.
/datum/ai_api_click_snapshot/proc/started_switching(obj/machinery/target)
	return !was_switching && get_switching(target)
