/// Builds a minimal engine on the test map and checks that supermatter_checklist reports its steps, NEXT and DONE correctly.
/datum/unit_test/ai_api_supermatter_checklist
	/// The pump of the test engine.
	var/obj/machinery/atmospherics/components/binary/pump/pump
	/// The crystal of the test engine.
	var/obj/machinery/power/supermatter_crystal/crystal
	/// The filter of the test engine.
	var/obj/machinery/atmospherics/components/trinary/filter/filter
	/// The connector on the pump's input network and the canister wrenched onto it.
	var/obj/machinery/atmospherics/components/unary/portables_connector/connector
	var/obj/machinery/portable_atmospherics/canister/nitrogen/canister
	/// A pump named bypass between the vent's network and nowhere, which must be off.
	var/obj/machinery/atmospherics/components/binary/pump/bypass
	/// The vent's pipe network.
	var/datum/pipenet/supply_network

/// Places the test engine: the crystal, a vent and scrubber beside it, a pump on the vent's network and a filter on the scrubber's.
/datum/unit_test/ai_api_supermatter_checklist/proc/build_engine()
	var/turf/origin = run_loc_floor_bottom_left
	crystal = allocate(/obj/machinery/power/supermatter_crystal, origin)
	var/obj/machinery/atmospherics/components/unary/vent_pump/vent = allocate(/obj/machinery/atmospherics/components/unary/vent_pump, get_step(origin, EAST))
	var/obj/machinery/atmospherics/pipe/smart/manifold4w/supply_pipe = allocate(/obj/machinery/atmospherics/pipe/smart/manifold4w, locate(origin.x + 2, origin.y, origin.z))
	pump = allocate(/obj/machinery/atmospherics/components/binary/pump, locate(origin.x + 3, origin.y, origin.z))
	var/obj/machinery/atmospherics/pipe/smart/manifold4w/input_pipe = allocate(/obj/machinery/atmospherics/pipe/smart/manifold4w, locate(origin.x + 4, origin.y, origin.z))
	var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber = allocate(/obj/machinery/atmospherics/components/unary/vent_scrubber, get_step(origin, NORTH))
	var/obj/machinery/atmospherics/pipe/smart/manifold4w/waste_pipe = allocate(/obj/machinery/atmospherics/pipe/smart/manifold4w, locate(origin.x, origin.y + 2, origin.z))
	filter = allocate(/obj/machinery/atmospherics/components/trinary/filter, locate(origin.x + 1, origin.y + 2, origin.z))
	connector = allocate(/obj/machinery/atmospherics/components/unary/portables_connector, locate(origin.x + 5, origin.y, origin.z))
	canister = allocate(/obj/machinery/portable_atmospherics/canister/nitrogen, locate(origin.x + 5, origin.y, origin.z))
	bypass = allocate(/obj/machinery/atmospherics/components/binary/pump, locate(origin.x + 2, origin.y + 1, origin.z))
	bypass.override_naming = TRUE
	bypass.name = "test bypass pump"
	bypass.setDir(NORTH)
	bypass.set_init_directions()
	connector.setDir(WEST)
	connector.set_init_directions()
	connector.connected_device = canister
	vent.setDir(EAST)
	vent.set_init_directions()
	scrubber.setDir(NORTH)
	scrubber.set_init_directions()
	pump.setDir(WEST)
	pump.set_init_directions()
	filter.setDir(EAST)
	filter.set_init_directions()
	var/list/devices = list(vent, supply_pipe, pump, input_pipe, scrubber, waste_pipe, filter, connector, bypass)
	for(var/obj/machinery/atmospherics/device as anything in devices)
		device.atmos_init()
	supply_network = new
	supply_network.build_pipenet_blocking(supply_pipe)
	var/datum/pipenet/waste_network = new
	waste_network.build_pipenet_blocking(waste_pipe)
	var/datum/pipenet/input_network = new
	input_network.build_pipenet_blocking(input_pipe)
	input_network.air.moles[/datum/gas/nitrogen] = 100
	input_network.air.temperature = T20C

/// Returns the checker's step of the name, after running the checks again.
/datum/unit_test/ai_api_supermatter_checklist/proc/run_step(step_name, datum/ai_api_sm_checker/checker)
	RETURN_TYPE(/datum/ai_api_sm_step)
	checker.run_checks()
	for(var/datum/ai_api_sm_step/step as anything in checker.steps)
		if(step.name == step_name)
			return step
	return null

/datum/unit_test/ai_api_supermatter_checklist/Run()
	build_engine()
	var/datum/ai_api_sm_engine/engine = new(crystal)
	TEST_ASSERT(length(engine.vents) == 1 && length(engine.scrubbers) == 1, "The engine must find the vent and the scrubber beside the crystal, found [length(engine.vents)] and [length(engine.scrubbers)].")
	TEST_ASSERT(pump in engine.devices, "The engine must follow the vent's network to the pump.")
	TEST_ASSERT(filter in engine.devices, "The engine must follow the scrubber's network to the filter.")
	var/datum/ai_api_sm_checker/checker = new(engine)
	pump.set_is_operational(TRUE)
	bypass.set_is_operational(TRUE)
	bypass.set_on(FALSE)

	// Coolant source: a wrenched canister counts with its valve closed, a drained one only while the loop holds nitrogen.
	canister.valve_open = FALSE
	var/datum/ai_api_sm_step/source = run_step("Coolant source", checker)
	TEST_ASSERT(source?.status == AI_API_SM_DONE, "A wrenched canister with gas and its valve closed must be a DONE source, was [source?.status]: [source?.detail].")
	canister.air_contents.remove_ratio(1)
	source = run_step("Coolant source", checker)
	TEST_ASSERT(source?.status == AI_API_SM_MISSING, "A drained canister and an empty loop must be MISSING, was [source?.status].")
	TEST_ASSERT(findtext(checker.render(), "full N2 canister"), "The fix must say to wrench a full N2 canister: [checker.render()]")
	TEST_ASSERT(!findtext(checker.render(), "Open the valve"), "No fix may ask for the canister valve to be opened.")
	supply_network.air.moles[/datum/gas/nitrogen] = AI_API_SM_LOOP_N2_MIN * 2
	source = run_step("Coolant source", checker)
	TEST_ASSERT(source?.status == AI_API_SM_DONE, "A drained canister is fine once the loop holds the nitrogen, was [source?.status]: [source?.detail].")

	// Injection pump: off is MISSING, on below max is MISSING, on at max is DONE.
	pump.set_on(FALSE)
	var/datum/ai_api_sm_step/off_step = run_step("Injection pumps", checker)
	TEST_ASSERT(off_step?.status == AI_API_SM_MISSING, "An injection pump that is off must be MISSING, was [off_step?.status].")
	TEST_ASSERT(checker.get_next_step()?.name != "Coolant source", "The next step must not be the coolant source once the loop is filled.")
	var/text = checker.render()
	TEST_ASSERT(findtext(text, "Injection pumps"), "The report must show the injection pumps: [text]")
	TEST_ASSERT(findtext(text, "([pump.x],[pump.y])"), "The report must name the pump's coordinates: [text]")
	TEST_ASSERT(findtext(text, "interface_set_power"), "The fix must name the tool: [text]")
	pump.set_on(TRUE)
	pump.target_pressure = ONE_ATMOSPHERE
	var/datum/ai_api_sm_step/low_step = run_step("Injection pumps", checker)
	TEST_ASSERT(low_step?.status == AI_API_SM_MISSING, "An injection pump on below max pressure must be MISSING, was [low_step?.status]: [low_step?.detail].")
	TEST_ASSERT(findtext(checker.render(), "pressure:[AI_API_SM_INJECT_PRESSURE]"), "The fix must set the pressure to max: [checker.render()]")
	pump.target_pressure = MAX_OUTPUT_PRESSURE
	var/datum/ai_api_sm_step/on_step = run_step("Injection pumps", checker)
	TEST_ASSERT(on_step?.status == AI_API_SM_DONE, "An injection pump on at max must be DONE even with an empty input, was [on_step?.status]: [on_step?.detail].")

	// Bypass: on is MISSING with a fix, off is DONE.
	bypass.set_on(TRUE)
	var/datum/ai_api_sm_step/bypass_step = run_step("Bypass off", checker)
	TEST_ASSERT(bypass_step?.status == AI_API_SM_MISSING, "A bypass pump that is on must be MISSING, was [bypass_step?.status].")
	TEST_ASSERT(length(bypass_step.fixes) && findtext(bypass_step.fixes[1], "on false"), "The bypass fix must turn it off: [bypass_step.fixes.Join()]")
	bypass.set_on(FALSE)
	bypass_step = run_step("Bypass off", checker)
	TEST_ASSERT(bypass_step?.status == AI_API_SM_DONE, "A bypass pump that is off must be DONE, was [bypass_step?.status].")

	// Topology: a pump from the vents' network to the scrubbers' network is a bypass whatever its name.
	var/datum/pipenet/input_net = pump.parents[1]
	var/datum/pipenet/output_net = pump.parents[2]
	TEST_ASSERT(!engine.is_bypass_pump(pump), "The injection pump must not be a bypass.")
	engine.supply_depth[input_net] = 0
	engine.waste_depth[output_net] = 0
	TEST_ASSERT(engine.is_bypass_pump(pump), "A pump from a vent network to a scrubber network must be a bypass.")
	TEST_ASSERT(!(pump in engine.get_loop_pumps()), "A bypass pump must not count as an injection pump.")

	var/datum/ai_api_sm_step/filter_step = run_step("Filters", checker)
	TEST_ASSERT(filter_step?.status == AI_API_SM_MISSING, "A filter that is off and not set to nitrogen must be MISSING, was [filter_step?.status].")
	filter.set_is_operational(TRUE)
	filter.on = TRUE
	filter.filter_type = list(/datum/gas/nitrogen)
	filter_step = run_step("Filters", checker)
	TEST_ASSERT(!findtext(filter_step.detail, "OFF") && !findtext(filter_step.detail, "not set to nitrogen"), "A powered filter set to nitrogen must pass those checks: [filter_step.detail]")

/// Checks that the chamber air alarm steps come last before the emitters, wait while coolant does not flow, and are asked for once it does.
/datum/unit_test/ai_api_supermatter_alarm_order
	parent_type = /datum/unit_test/ai_api_supermatter_checklist

/// Makes the test engine's vent wrong for the chamber air alarm and returns it, so the alarm step has something to ask for.
/datum/unit_test/ai_api_supermatter_alarm_order/proc/spoil_vent(datum/ai_api_sm_engine/engine)
	var/obj/machinery/atmospherics/components/unary/vent_pump/vent = engine.vents[1]
	vent.internal_pressure_bound = 100
	return vent

/// Sets the test engine up so coolant flows: a canister with gas, the injection pump on at max, and nitrogen in the loop.
/datum/unit_test/ai_api_supermatter_alarm_order/proc/start_coolant()
	canister.valve_open = FALSE
	pump.set_is_operational(TRUE)
	pump.set_on(TRUE)
	pump.target_pressure = MAX_OUTPUT_PRESSURE
	bypass.set_is_operational(TRUE)
	bypass.set_on(FALSE)
	supply_network.air.moles[/datum/gas/nitrogen] = AI_API_SM_LOOP_N2_MIN * 2

/datum/unit_test/ai_api_supermatter_alarm_order/Run()
	build_engine()
	var/datum/ai_api_sm_engine/engine = new(crystal)
	var/datum/ai_api_sm_checker/checker = new(engine)
	spoil_vent(engine)
	start_coolant()
	pump.set_on(FALSE)
	checker.run_checks()
	var/count = length(checker.steps)
	TEST_ASSERT_EQUAL(checker.steps[count - 3].name, "Alarm vents", "The chamber alarm vents must come just before the scrubbers and the emitters.")
	TEST_ASSERT_EQUAL(checker.steps[count - 2].name, "Alarm scrubbers", "The chamber alarm scrubbers must come right before the emitters.")
	TEST_ASSERT_EQUAL(checker.steps[count - 1].name, "Emitters", "The emitters must follow the air alarm steps.")
	var/datum/ai_api_sm_step/waiting = run_step("Alarm vents", checker)
	TEST_ASSERT_EQUAL(waiting?.status, AI_API_SM_WAIT, "The alarm step must be WAIT while the injection pump is off: [waiting?.detail].")
	TEST_ASSERT(findtext(waiting.detail, "until coolant flows"), "The WAIT step must give the reason: [waiting.detail]")
	TEST_ASSERT(checker.get_next_step() != waiting, "A WAIT step must never be NEXT.")
	TEST_ASSERT(findtext(checker.render(), "Do only the NEXT step"), "The checklist must tell the reader to do only the NEXT step: [checker.render()]")
	start_coolant()
	var/datum/ai_api_sm_step/ready = run_step("Alarm vents", checker)
	TEST_ASSERT_EQUAL(ready?.status, AI_API_SM_MISSING, "The alarm step must be asked for once coolant flows, was [ready?.status]: [ready?.detail].")

/// Checks that the air_alarm tool refuses to drain the chamber while coolant does not flow, and allows it once it does.
/datum/unit_test/ai_api_supermatter_alarm_guard
	parent_type = /datum/unit_test/ai_api_supermatter_alarm_order

/datum/unit_test/ai_api_supermatter_alarm_guard/Run()
	build_engine()
	var/datum/ai_api_sm_engine/engine = new(crystal)
	var/datum/ai_api_tool/awareness/interface/air_alarm/tool = allocate(/datum/ai_api_tool/awareness/interface/air_alarm)
	start_coolant()
	pump.set_on(FALSE)
	var/datum/ai_api_air_alarm_plan/siphon = new(tool)
	siphon.wanted_direction = ATMOS_DIRECTION_SIPHONING
	var/refusal = tool.get_chamber_refusal(siphon, engine.vents, engine.scrubbers)
	TEST_ASSERT(findtext(refusal, "finish the coolant steps first (supermatter_checklist)"), "Siphoning chamber vents without coolant must be refused: [refusal]")
	var/datum/ai_api_air_alarm_plan/internal_zero = new(tool)
	internal_zero.wanted_internal = 0
	TEST_ASSERT(tool.get_chamber_refusal(internal_zero, engine.vents, engine.scrubbers), "Internal pressure 0 without coolant must be refused.")
	var/datum/ai_api_air_alarm_plan/scrub_all = new(tool)
	scrub_all.wanted_gases = assoc_to_values(scrub_all.get_gas_paths())
	TEST_ASSERT(tool.get_chamber_refusal(scrub_all, engine.vents, engine.scrubbers), "Scrubbing every gas without coolant must be refused.")
	var/datum/ai_api_air_alarm_plan/harmless = new(tool)
	harmless.wanted_widenet = FALSE
	TEST_ASSERT_NULL(tool.get_chamber_refusal(harmless, engine.vents, engine.scrubbers), "A change that does not drain the chamber must not be refused.")
	start_coolant()
	TEST_ASSERT_NULL(tool.get_chamber_refusal(siphon, engine.vents, engine.scrubbers), "With coolant flowing the same change must be allowed.")
