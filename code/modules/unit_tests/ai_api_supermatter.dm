/// Builds a minimal engine on the test map and checks that supermatter_checklist reports its steps, NEXT and DONE correctly.
/datum/unit_test/ai_api_supermatter_checklist
	/// The pump of the test engine.
	var/obj/machinery/atmospherics/components/binary/pump/pump
	/// The crystal of the test engine.
	var/obj/machinery/power/supermatter_crystal/crystal
	/// The filter of the test engine.
	var/obj/machinery/atmospherics/components/trinary/filter/filter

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
	vent.setDir(EAST)
	vent.set_init_directions()
	scrubber.setDir(NORTH)
	scrubber.set_init_directions()
	pump.setDir(WEST)
	pump.set_init_directions()
	filter.setDir(EAST)
	filter.set_init_directions()
	var/list/devices = list(vent, supply_pipe, pump, input_pipe, scrubber, waste_pipe, filter)
	for(var/obj/machinery/atmospherics/device as anything in devices)
		device.atmos_init()
	var/datum/pipenet/supply_network = new
	supply_network.build_pipenet_blocking(supply_pipe)
	var/datum/pipenet/waste_network = new
	waste_network.build_pipenet_blocking(waste_pipe)
	var/datum/pipenet/input_network = new
	input_network.build_pipenet_blocking(input_pipe)
	input_network.air.moles[/datum/gas/nitrogen] = 100
	input_network.air.temperature = T20C

/// Returns the checker's step of the name, after running the checks again.
/datum/unit_test/ai_api_supermatter_checklist/proc/run_step(step_name, datum/ai_api_sm_checker/checker)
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

	pump.set_on(FALSE)
	pump.set_is_operational(TRUE)
	var/datum/ai_api_sm_step/off_step = run_step("Loop pumps", checker)
	TEST_ASSERT(off_step?.status == AI_API_SM_MISSING, "A loop pump that is off must be MISSING, was [off_step?.status].")
	TEST_ASSERT(checker.get_next_step() == off_step, "The off pump must be the first MISSING step, NEXT was [checker.get_next_step()?.name].")
	var/text = checker.render()
	TEST_ASSERT(findtext(text, "MISSING [AI_API_SM_NEXT] Loop pumps"), "The report must mark the loop pumps NEXT: [text]")
	TEST_ASSERT(findtext(text, "([pump.x],[pump.y])"), "The report must name the pump's coordinates: [text]")
	TEST_ASSERT(findtext(text, "interface_set_power"), "The fix must name the tool: [text]")

	pump.set_on(TRUE)
	var/datum/ai_api_sm_step/on_step = run_step("Loop pumps", checker)
	TEST_ASSERT(on_step?.status == AI_API_SM_DONE, "A powered pump that is on with gas on its input must be DONE, was [on_step?.status]: [on_step?.detail].")
	TEST_ASSERT(checker.get_next_step() != on_step, "Once the pump is on, the next step must be a later one.")

	var/datum/ai_api_sm_step/filter_step = run_step("Filters", checker)
	TEST_ASSERT(filter_step?.status == AI_API_SM_MISSING, "A filter that is off and not set to nitrogen must be MISSING, was [filter_step?.status].")
	filter.set_is_operational(TRUE)
	filter.on = TRUE
	filter.filter_type = list(/datum/gas/nitrogen)
	filter_step = run_step("Filters", checker)
	TEST_ASSERT(!findtext(filter_step.detail, "OFF") && !findtext(filter_step.detail, "not set to nitrogen"), "A powered filter set to nitrogen must pass those checks: [filter_step.detail]")
