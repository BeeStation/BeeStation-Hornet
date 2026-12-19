// Tools the AI rarely needs. They are declared deferred and the AI switches a group on with more_tools; it then stays offered.

/// The extra groups the AI has switched on, by label.
/datum/ai_api_brain/ai/var/list/unlocked_tool_groups = list()

/// Returns group label to the tools of the group, for the groups more_tools can offer.
/datum/ai_api_brain/ai/proc/get_extra_tool_groups()
	RETURN_TYPE(/list)
	var/static/list/groups = list(
		AI_API_TOOL_GROUP_HOLOPAD = list(
			/datum/ai_api_tool/awareness/control/holopad_project,
			/datum/ai_api_tool/awareness/control/holopad_end,
			/datum/ai_api_tool/silicon_speech/say_holopad,
			/datum/ai_api_tool/awareness/control/set_hologram_appearance,
		),
		AI_API_TOOL_GROUP_RECORDS = list(
			/datum/ai_api_tool/awareness/crew_manifest,
			/datum/ai_api_tool/awareness/records/crew_record,
			/datum/ai_api_tool/awareness/records/find_records,
		),
		AI_API_TOOL_GROUP_SURVEILLANCE = list(
			/datum/ai_api_tool/awareness/control/listen_intercom,
			/datum/ai_api_tool/awareness/control/list_listening,
			/datum/ai_api_tool/awareness/control/take_photo,
			/datum/ai_api_tool/awareness/control/list_photos,
			/datum/ai_api_tool/awareness/control/radio_settings,
		),
		AI_API_TOOL_GROUP_APPEARANCE = list(
			/datum/ai_api_tool/awareness/control/view_core,
			/datum/ai_api_tool/awareness/control/toggle_anchor,
			/datum/ai_api_tool/awareness/control/toggle_camera_light,
			/datum/ai_api_tool/awareness/control/set_sensor_hud,
			/datum/ai_api_tool/awareness/control/set_core_display,
		),
		AI_API_TOOL_GROUP_STATION = list(
			/datum/ai_api_tool/awareness/station_status,
			/datum/ai_api_tool/awareness/control/firelock_control,
		),
		AI_API_TOOL_GROUP_REFERENCE = list(
			/datum/ai_api_tool/game_reference/search_game_data,
			/datum/ai_api_tool/game_reference/get_game_data,
			/datum/ai_api_tool/game_reference/list_subtypes,
		),
	)
	return groups

/// Returns the typepaths of every extra tool, in group order.
/datum/ai_api_brain/ai/proc/get_extra_tool_types()
	var/list/types = list()
	var/list/groups = get_extra_tool_groups()
	for(var/label in groups)
		types += groups[label]
	return types

/**
 * Offers a group of rarely used tools. The tools are declared in every request, deferred, so this costs nothing until
 * it is called; the offer reaches the model in the next request and lasts for the round.
 */
/datum/ai_api_tool/more_tools
	name = "more_tools"
	description = "Offer more tools from your next step. holopad: hologram, speech; records: crew files; surveillance: intercoms, photos; appearance: eye, core; station: status, firelocks; reference: game data."

/datum/ai_api_tool/more_tools/build_input_schema()
	return make_schema(list("group" = choice_property("Group to offer.", list(AI_API_TOOL_GROUP_HOLOPAD, AI_API_TOOL_GROUP_RECORDS, AI_API_TOOL_GROUP_SURVEILLANCE, AI_API_TOOL_GROUP_APPEARANCE, AI_API_TOOL_GROUP_STATION, AI_API_TOOL_GROUP_REFERENCE))), list("group"))

/datum/ai_api_tool/more_tools/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/ai/ai_brain = brain
	if(!istype(ai_brain))
		return error("Only the AI has extra tool groups.")
	var/list/groups = ai_brain.get_extra_tool_groups()
	var/group = get_choice_arg(input, "group", assoc_to_keys(groups))
	if(!group)
		return error("group must be one of: [english_list(assoc_to_keys(groups))].")
	if(!ai_brain.defer_tools)
		return success("All your tools are already available.")
	var/list/names = list()
	for(var/tool_name in ai_brain.tools_by_name)
		var/datum/ai_api_tool/tool = ai_brain.tools_by_name[tool_name]
		if(tool.type in groups[group])
			names += tool_name
	if(!(group in ai_brain.unlocked_tool_groups))
		ai_brain.unlocked_tool_groups += group
		// Updated here, not by refresh_tools(), so the model is not woken by an event about its own request.
		ai_brain.update_active_tools()
	return success("Offered: [english_list(names)]. They can be used from your next step.")

/// Says how to get a tool the AI called before it was offered.
/datum/ai_api_brain/ai/get_offer_hint(tool_name)
	var/group = deferred_tool_names[tool_name]
	if(group && (group in get_extra_tool_groups()))
		return " Offer it with more_tools group=[group], then use it in your next step."
	return ""
