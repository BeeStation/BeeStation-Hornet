/**
 * Finds the air alarm of an area by the area's name ("Engineering"), so the model does not need to search for the alarm first. The lookup is shared (ai_api_awareness_area.dm).
 *
 * The alarm need not be in view: the game decides whether the silicon may use it (get_refusal), as for any alarm.
 */

/// Resolves a target that names an area to its alarm. Returns list(viewer, alarm, error) like resolve(), or null if no area has that name.
/datum/ai_api_tool/awareness/interface/air_alarm/proc/resolve_by_area(datum/ai_api_brain/brain, list/input)
	var/query = get_text_arg(input, "target", AI_API_UI_MAX_TARGET_LENGTH)
	if(!query || query[1] == "#")
		return null
	var/list/found = find_devices_by_area(query, list(/obj/machinery/airalarm))
	if(!length(found))
		return null
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return list(null, null, missing_body_text)
	var/problem = get_problem(viewer, need_eye = FALSE)
	if(problem)
		return list(null, null, problem)
	var/list/usable = list()
	var/refusal
	for(var/obj/machinery/airalarm/alarm as anything in found)
		var/alarm_refusal = GLOB.ai_api_ui_bridge.get_refusal(viewer, alarm)
		if(alarm_refusal)
			refusal ||= alarm_refusal
		else
			usable += alarm
	if(!length(usable))
		return list(null, null, "The air alarm of \"[echo_text(query)]\" cannot be used: [refusal]")
	if(length(usable) > 1)
		return list(null, null, "[length(usable)] air alarms match \"[echo_text(query)]\": [describe_area_devices(brain, usable)]. Call air_alarm again with one #handle as target.")
	return list(viewer, usable[1], null)
