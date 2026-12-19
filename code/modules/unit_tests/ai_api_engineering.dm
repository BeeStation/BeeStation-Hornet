/// Name that no device, area or crystal has.
#define AI_API_ENGINEERING_UNKNOWN "zzz no such thing"

/// Spawns an AI with a brain pointed at it for the engineering tool tests.
/datum/unit_test/ai_api_engineering
	abstract_type = /datum/unit_test/ai_api_engineering
	/// The AI the tools act as.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain

/datum/unit_test/ai_api_engineering/Run()
	ai = allocate_ai_api_test_ai()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai

/datum/unit_test/ai_api_engineering/Destroy()
	brain?.pawn = null
	return ..()

/// Runs a tool and asserts that it refuses with an error whose text contains the hint.
/datum/unit_test/ai_api_engineering/proc/assert_error(tool_type, list/input, hint)
	var/datum/ai_api_tool/tool = allocate(tool_type)
	var/datum/ai_api_tool_result/result = tool.execute(brain, input)
	TEST_ASSERT(result.is_error, "[tool_type] must return an error for [json_encode(input)].")
	TEST_ASSERT(findtext(result.text, hint), "[tool_type] error must mention \"[hint]\" but said: [result.text]")

/// Checks that unknown or missing names give an error that says what to call.
/datum/unit_test/ai_api_engineering/unknown_names

/datum/unit_test/ai_api_engineering/unknown_names/Run()
	. = ..()
	assert_error(/datum/ai_api_tool/awareness/engineering/atmos_scan, list("target" = AI_API_ENGINEERING_UNKNOWN), "search_view")
	assert_error(/datum/ai_api_tool/awareness/engineering/atmos_scan, list(), "target")
	assert_error(/datum/ai_api_tool/awareness/engineering/pipe_trace, list("target" = AI_API_ENGINEERING_UNKNOWN), "search_view")
	assert_error(/datum/ai_api_tool/awareness/engineering/pipe_trace, list(), "target")
	assert_error(/datum/ai_api_tool/awareness/engineering/supermatter_status, list("name" = AI_API_ENGINEERING_UNKNOWN), "crystal")

/// Checks that supermatter_status says plainly when there is no crystal to read.
/datum/unit_test/ai_api_engineering/no_crystal

/datum/unit_test/ai_api_engineering/no_crystal/Run()
	. = ..()
	for(var/obj/machinery/power/supermatter_crystal/crystal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/supermatter_crystal))
		crystal.include_in_cims = FALSE
	assert_error(/datum/ai_api_tool/awareness/engineering/supermatter_status, list(), "no crystals")

/// Checks that atmos_scan reads a canister's gas, and a pump and pipe network's ports.
/datum/unit_test/ai_api_engineering/scan_and_trace

/datum/unit_test/ai_api_engineering/scan_and_trace/Run()
	. = ..()
	var/turf/pump_turf = run_loc_floor_bottom_left
	var/turf/pipe_turf = get_step(pump_turf, EAST)
	var/turf/far_turf = get_step(pipe_turf, EAST)
	var/obj/machinery/portable_atmospherics/canister/oxygen/canister = allocate(/obj/machinery/portable_atmospherics/canister/oxygen, get_step(pump_turf, NORTH))
	var/obj/machinery/atmospherics/components/binary/pump/pump = allocate(/obj/machinery/atmospherics/components/binary/pump, pump_turf)
	var/obj/machinery/atmospherics/pipe/smart/manifold4w/pipe = allocate(/obj/machinery/atmospherics/pipe/smart/manifold4w, pipe_turf)
	var/obj/machinery/atmospherics/components/binary/pump/far_pump = allocate(/obj/machinery/atmospherics/components/binary/pump, far_turf)
	pump.setDir(EAST)
	pump.set_init_directions()
	far_pump.setDir(EAST)
	far_pump.set_init_directions()
	build_network(list(pump, pipe, far_pump), pipe)

	var/datum/ai_api_tool/awareness/engineering/atmos_scan/scan_tool = allocate(/datum/ai_api_tool/awareness/engineering/atmos_scan)
	var/datum/ai_api_tool_result/canister_result = scan_tool.scan_thing(canister)
	TEST_ASSERT(!canister_result.is_error, "Scanning a canister must succeed: [canister_result.text]")
	TEST_ASSERT(findtext(canister_result.text, "Oxygen"), "A canister of oxygen must read as oxygen: [canister_result.text]")
	var/datum/ai_api_tool_result/pump_result = scan_tool.scan_thing(pump)
	TEST_ASSERT(!pump_result.is_error && findtext(pump_result.text, "port 1") && findtext(pump_result.text, "port 2"), "A pump must give a reading per port: [pump_result.text]")

	var/datum/ai_api_tool/awareness/engineering/pipe_trace/trace_tool = allocate(/datum/ai_api_tool/awareness/engineering/pipe_trace)
	var/datum/ai_api_tool_result/trace_result = trace_tool.trace(pump)
	TEST_ASSERT(!trace_result.is_error, "Tracing a pump must succeed: [trace_result.text]")
	TEST_ASSERT(findtext(trace_result.text, far_pump.name), "The trace must name the pump on the other side of the pipe: [trace_result.text]")
	TEST_ASSERT(findtext(trace_result.text, "target [round(far_pump.target_pressure)] kPa"), "The trace must give the pump's target pressure: [trace_result.text]")
	TEST_ASSERT(findtext(trace_result.text, "not connected to a pipe network"), "The unconnected port must say so: [trace_result.text]")

/// Builds the pipe network of the devices, as the game does at round start, starting from the base. The test room has no air controller run.
/datum/unit_test/ai_api_engineering/scan_and_trace/proc/build_network(list/devices, obj/machinery/atmospherics/base)
	for(var/obj/machinery/atmospherics/device as anything in devices)
		device.atmos_init()
	var/datum/pipenet/network = new
	network.build_pipenet_blocking(base)

#undef AI_API_ENGINEERING_UNKNOWN
