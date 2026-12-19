/**
 * Sets the vents and scrubbers of an air alarm in one call, the way a player does in its window, and says what they ended up as.
 *
 * Wraps the alarm's own interface: every change is a ui_act of the alarm run through the interface bridge, so the game
 * keeps deciding who may use it (AI control wire, short circuit, range, power). Used by both the AI and a cyborg.
 */
/datum/ai_api_tool/awareness/interface/air_alarm
	name = "air_alarm"
	description = "Read or set an air alarm's vents and scrubbers in one call. Omit changes to just read; devices are listed with #handle."
	viewer_type = /mob/living/silicon
	missing_body_text = "You have no silicon body."

/datum/ai_api_tool/awareness/interface/air_alarm/build_input_schema()
	var/list/scrubber_properties = list(
		"gases" = list("type" = list("string", "array"), "items" = list("type" = "string"), "description" = "List of gas ids to filter (\"plasma\", \"o2\"), or \"all\"."),
		"all_except" = list("type" = "array", "items" = list("type" = "string"), "description" = "With gases \"all\": gas ids not to filter."),
		"widenet" = list("type" = "boolean", "description" = "Scrub the tiles around too."),
		"mode" = choice_property("scrubbing filters the gases; siphon takes everything.", assoc_to_keys(AI_API_AIR_ALARM_SCRUB_MODES)),
	)
	var/list/vent_properties = list(
		"direction" = choice_property("release pushes gas out; siphon pulls it in.", assoc_to_keys(AI_API_AIR_ALARM_DIRECTIONS)),
		"checks" = choice_property("Pressure limits that stop the vent.", assoc_to_keys(AI_API_AIR_ALARM_CHECKS)),
		"internal_target" = number_property("kPa of the pipe. With the internal check, 0 emits until the pipe is empty.", 0, ATMOS_PUMP_MAX_PRESSURE),
		"external_target" = number_property("kPa of the room at which the vent stops.", 0, ATMOS_PUMP_MAX_PRESSURE),
	)
	var/list/properties = list(
		"target" = text_property("Area name (\"Engineering\"), alarm name, \"x,y\" or #handle.", AI_API_UI_MAX_TARGET_LENGTH),
		"devices" = list("type" = "array", "items" = list("type" = "string"), "maxItems" = AI_API_AIR_ALARM_MAX_DEVICES, "description" = "#handles of vents or scrubbers to change. Default: all of the alarm's."),
		"scrubbers" = list("type" = "object", "properties" = scrubber_properties, "description" = "Scrubber settings."),
		"vents" = list("type" = "object", "properties" = vent_properties, "description" = "Vent settings."),
		"alarm_mode" = text_property("Mode name from the alarm. Applied first: it resets every device.", AI_API_AIR_ALARM_MAX_WORD),
	)
	return make_schema(properties, list("target"))

/datum/ai_api_tool/awareness/interface/air_alarm/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/list/resolved = resolve_by_area(brain, input) || resolve(brain, input)
	if(resolved[3])
		return error(resolved[3])
	var/mob/living/silicon/viewer = resolved[1]
	var/obj/machinery/airalarm/alarm = resolved[2]
	if(!istype(alarm))
		return error("[resolved[2]] is not an air alarm. Name an air alarm in view, its \"x,y\" or its #handle.")
	var/area/alarm_area = get_alarm_area(alarm)
	var/list/vents = alarm_area.air_vents.Copy()
	var/list/scrubbers = alarm_area.air_scrubbers.Copy()
	var/datum/ai_api_handle_table/handles = brain.get_handles()
	var/datum/ai_api_air_alarm_plan/plan = new(src)
	var/problem = plan.parse(input, handles, vents + scrubbers)
	if(problem)
		return error(problem)
	if(plan.wanted_mode && !plan.find_mode(alarm))
		return error("The alarm has no mode called [echo_text(plan.wanted_mode)]. Its modes: [english_list(plan.list_mode_names(alarm))].")
	if(plan.selected_devices)
		vents &= plan.selected_devices
		scrubbers &= plan.selected_devices
	var/refusal = plan.has_changes() ? get_chamber_refusal(plan, vents, scrubbers) : null
	if(refusal)
		return error(refusal)
	var/list/lines = list("Air alarm [alarm.name] [ai_api_handle_tag(handles, alarm)] controls [length(vents)] vents and [length(scrubbers)] scrubbers of [alarm_area.name]. Mode: [alarm.selected_mode?.name || "none"].")
	if(plan.has_changes())
		lines += change_devices(viewer, alarm, plan, vents, scrubbers)
	lines += describe_devices(vents, scrubbers, handles)
	return success(lines.Join("\n"))

/// Returns the area whose vents and scrubbers the alarm's interface lists and changes.
/datum/ai_api_tool/awareness/interface/air_alarm/proc/get_alarm_area(obj/machinery/airalarm/alarm)
	return alarm.connected_sensor ? get_area(alarm.connected_sensor) : get_area(alarm)

/// Returns the reason the plan is refused, or null: it would drain a supermatter chamber's vents or scrubbers while coolant is not flowing.
/datum/ai_api_tool/awareness/interface/air_alarm/proc/get_chamber_refusal(datum/ai_api_air_alarm_plan/plan, list/vents, list/scrubbers)
	var/drains_vents = plan.changes_vents_to_drain()
	var/drains_scrubbers = plan.changes_scrubbers_to_drain()
	if(!(drains_vents || drains_scrubbers) || !(length(vents) || length(scrubbers)))
		return null
	var/atom/place = length(vents) ? vents[1] : scrubbers[1]
	for(var/obj/machinery/power/supermatter_crystal/crystal in range(AI_API_SM_ENGINE_RANGE, place))
		var/datum/ai_api_sm_engine/engine = new(crystal)
		var/in_chamber = (drains_vents && length(vents & engine.vents)) || (drains_scrubbers && length(scrubbers & engine.scrubbers))
		var/datum/ai_api_sm_checker/checker = new(engine)
		if(!in_chamber || checker.is_coolant_flowing())
			continue
		return "Refused: this alarm controls the supermatter chamber's vents, and coolant is not flowing. Siphoning, internal pressure 0 or scrubbing every gas now would drop the chamber pressure and break the crystal. Finish the coolant steps first (supermatter_checklist), then set the air alarm last."
	return null

/// Applies the plan and returns the line that says how it went. A refusal of the game ends it and is reported.
/datum/ai_api_tool/awareness/interface/air_alarm/proc/change_devices(mob/living/silicon/viewer, obj/machinery/airalarm/alarm, datum/ai_api_air_alarm_plan/plan, list/vents, list/scrubbers)
	log_game("[key_name(viewer)] (AI API) set the devices of [alarm.type] with the air_alarm tool.")
	var/datum/ai_api_air_alarm_worker/worker = new(viewer, alarm, plan)
	worker.apply(vents, scrubbers)
	var/result = "Ran [worker.acts] alarm action[worker.acts == 1 ? "" : "s"]."
	if(worker.problem)
		result = "[result] STOPPED: [worker.problem] Devices below show what was reached."
	else if(!worker.acts)
		result = "Everything was already as wanted; nothing was changed."
	qdel(worker)
	return result
