/**
 * Makes an air_alarm plan happen, one ui_act of the alarm at a time.
 *
 * Every change is the alarm's own ui_act, run by the bridge as the silicon, with the real refs of the devices of the
 * alarm's area. Whether the silicon may use the alarm (AI control wire, short, range, power) is the game's decision,
 * made again for every act. The worker only works out which acts are needed to reach the wanted state, so it never
 * toggles a gas that is already as wanted. The first refusal stops it, and its reason is kept in problem.
 */
/datum/ai_api_air_alarm_worker
	/// The silicon pressing the alarm's buttons.
	var/mob/living/silicon/viewer
	/// The alarm acted on.
	var/obj/machinery/airalarm/alarm
	/// Why the work stopped, or null.
	var/problem
	/// The acts run so far.
	var/acts = 0
	/// What the plan wants.
	var/datum/ai_api_air_alarm_plan/plan
	/// Gas ids by typepath, to name a gas in a toggle_filter act.
	var/list/gas_ids

/datum/ai_api_air_alarm_worker/New(mob/living/silicon/viewer, obj/machinery/airalarm/alarm, datum/ai_api_air_alarm_plan/plan)
	. = ..()
	src.viewer = viewer
	src.alarm = alarm
	src.plan = plan
	gas_ids = GLOB.meta_gas_info[META_GAS_ID]

/datum/ai_api_air_alarm_worker/Destroy()
	viewer = null
	alarm = null
	plan = null
	return ..()

/// Runs one ui_act of the alarm. Returns TRUE if the game ran it. A refusal or the act cap stops all later acts.
/datum/ai_api_air_alarm_worker/proc/act(action, list/params)
	if(problem)
		return FALSE
	if(acts >= AI_API_AIR_ALARM_MAX_ACTS)
		problem = "That needs more than [AI_API_AIR_ALARM_MAX_ACTS] changes in one call. Name fewer devices, or call air_alarm again for the rest."
		return FALSE
	acts++
	var/list/outcome = GLOB.ai_api_ui_bridge.run_action(viewer, alarm, action, params)
	if(outcome["refused"])
		problem = outcome["refused"]
		return FALSE
	return TRUE

/// Applies the plan to the devices. A mode goes first, since selecting one resets every device.
/datum/ai_api_air_alarm_worker/proc/apply(list/vents, list/scrubbers)
	if(plan.wanted_mode)
		select_mode()
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in vents)
		apply_to_vent(vent)
	for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber as anything in scrubbers)
		apply_to_scrubber(scrubber)

/// Selects the alarm's mode that has the name, if it has one.
/datum/ai_api_air_alarm_worker/proc/select_mode()
	var/datum/air_alarm_mode/mode = plan.find_mode(alarm)
	if(mode)
		act("mode", list("mode" = "[mode.type]"))

/// Sets one vent: direction, pressure targets and checks.
/datum/ai_api_air_alarm_worker/proc/apply_to_vent(obj/machinery/atmospherics/components/unary/vent_pump/vent)
	var/ref_text = REF(vent)
	if(!isnull(plan.wanted_direction) && vent.pump_direction != plan.wanted_direction)
		act("direction", list("ref" = ref_text, "val" = plan.wanted_direction))
	if(!isnull(plan.wanted_internal) && vent.internal_pressure_bound != plan.wanted_internal)
		act("set_internal_pressure", list("ref" = ref_text, "value" = plan.wanted_internal))
	if(!isnull(plan.wanted_external) && vent.external_pressure_bound != plan.wanted_external)
		act("set_external_pressure", list("ref" = ref_text, "value" = plan.wanted_external))
	if(!isnull(plan.wanted_checks) && vent.pressure_checks != plan.wanted_checks)
		// The alarm's incheck sets the checks to val XOR the internal bit, whatever they were: so val is the wanted checks XOR that bit.
		act("incheck", list("ref" = ref_text, "val" = plan.wanted_checks ^ ATMOS_INTERNAL_BOUND))

/// Sets one scrubber: widenet, mode and, in one act, every gas that is not yet as wanted.
/datum/ai_api_air_alarm_worker/proc/apply_to_scrubber(obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber)
	var/ref_text = REF(scrubber)
	if(!isnull(plan.wanted_widenet) && !!scrubber.widenet != !!plan.wanted_widenet)
		act("widenet", list("ref" = ref_text, "val" = plan.wanted_widenet))
	if(!isnull(plan.wanted_scrub_mode) && !!scrubber.scrubbing != !!plan.wanted_scrub_mode)
		act("scrubbing", list("ref" = ref_text, "val" = plan.wanted_scrub_mode))
	if(isnull(plan.wanted_gases))
		return
	var/list/to_toggle = (plan.wanted_gases - scrubber.filter_types) | (scrubber.filter_types - plan.wanted_gases)
	var/list/ids = list()
	for(var/gas_path in to_toggle)
		if(gas_ids[gas_path])
			ids += gas_ids[gas_path]
	if(length(ids))
		act("toggle_filter", list("ref" = ref_text, "val" = ids))
