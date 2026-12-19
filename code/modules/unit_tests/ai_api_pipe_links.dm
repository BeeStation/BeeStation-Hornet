/// Pipe, pump, pipe and vent in a row: the network the pipe link and layout tests read.
/datum/unit_test/ai_api_engineering/pipe_links
	abstract_type = /datum/unit_test/ai_api_engineering/pipe_links
	/// The pipe at the input of the pump.
	var/obj/machinery/atmospherics/pipe/smart/manifold4w/input_pipe
	/// The pump between the pipes.
	var/obj/machinery/atmospherics/components/binary/pump/pump
	/// The pipe at the output of the pump.
	var/obj/machinery/atmospherics/pipe/smart/manifold4w/output_pipe
	/// The vent at the end of the output pipe.
	var/obj/machinery/atmospherics/components/unary/vent_pump/vent

/// Places the row from the bottom left of the test room eastward and builds the pipe networks of both sides of the pump.
/datum/unit_test/ai_api_engineering/pipe_links/proc/build_row()
	var/turf/origin = run_loc_floor_bottom_left
	input_pipe = allocate(/obj/machinery/atmospherics/pipe/smart/manifold4w, origin)
	pump = allocate(/obj/machinery/atmospherics/components/binary/pump, locate(origin.x + 1, origin.y, origin.z))
	output_pipe = allocate(/obj/machinery/atmospherics/pipe/smart/manifold4w, locate(origin.x + 2, origin.y, origin.z))
	vent = allocate(/obj/machinery/atmospherics/components/unary/vent_pump, locate(origin.x + 3, origin.y, origin.z))
	pump.setDir(EAST)
	pump.set_init_directions()
	vent.setDir(WEST)
	vent.set_init_directions()
	for(var/obj/machinery/atmospherics/device as anything in list(input_pipe, pump, output_pipe, vent))
		device.atmos_init()
	var/datum/pipenet/input_network = new
	input_network.build_pipenet_blocking(input_pipe)
	var/datum/pipenet/output_network = new
	output_network.build_pipenet_blocking(output_pipe)
	// The first pipe of a built network is not given its network by the build, as the air controller does it at round start.
	input_pipe.replace_pipenet(null, input_network)
	output_pipe.replace_pipenet(null, output_network)

/// Checks that a device line shows where its other port leads, that port limits the trace to one network and that vents are only counted.
/datum/unit_test/ai_api_engineering/pipe_links/trace

/datum/unit_test/ai_api_engineering/pipe_links/trace/Run()
	. = ..()
	build_row()
	var/datum/ai_api_tool/awareness/engineering/pipe_trace/trace_tool = allocate(/datum/ai_api_tool/awareness/engineering/pipe_trace)

	var/datum/ai_api_tool_result/input_result = trace_tool.trace(input_pipe)
	TEST_ASSERT(findtext(input_result.text, "output[AI_API_ENG_LINK_ARROW]"), "The pump's line must show where its output leads: [input_result.text]")
	TEST_ASSERT(findtext(input_result.text, "pipe_trace with target"), "A result with links must say how to follow one: [input_result.text]")

	var/datum/ai_api_tool_result/port_result = trace_tool.trace(pump, null, 2)
	TEST_ASSERT(findtext(port_result.text, "Port 2") && !findtext(port_result.text, "Port 1"), "port 2 must trace only the output network: [port_result.text]")
	TEST_ASSERT(findtext(port_result.text, "1 vents, 0 scrubbers") && !findtext(port_result.text, vent.name), "Vents must be counted and not listed: [port_result.text]")

	var/datum/ai_api_tool_result/both_result = trace_tool.trace(pump)
	TEST_ASSERT(findtext(both_result.text, "Port 1") && findtext(both_result.text, "Port 2"), "Without port both networks must be traced: [both_result.text]")

/// Checks that a port is found by role or number and that a bad one lists the valid names.
/datum/unit_test/ai_api_engineering/pipe_links/ports

/datum/unit_test/ai_api_engineering/pipe_links/ports/Run()
	. = ..()
	build_row()
	var/datum/ai_api_tool/awareness/engineering/pipe_trace/trace_tool = allocate(/datum/ai_api_tool/awareness/engineering/pipe_trace)
	TEST_ASSERT_EQUAL(trace_tool.get_port_arg(pump, list("port" = "output")), 2, "The role output must be port 2.")
	TEST_ASSERT_EQUAL(trace_tool.get_port_arg(pump, list("port" = 1)), 1, "A number must name its port.")
	var/error_text = trace_tool.get_port_arg(pump, list("port" = "bogus"))
	TEST_ASSERT(istext(error_text) && findtext(error_text, "input") && findtext(error_text, "output"), "A bad port must list the valid names: [error_text]")
	TEST_ASSERT(istext(trace_tool.get_port_arg(input_pipe, list("port" = "output"))), "A pipe has no ports and must say so.")
	TEST_ASSERT(isnull(trace_tool.get_port_arg(pump, list())), "No port given must mean all ports.")

/// Checks that pipe_vents lists the vent of the network, by name, position and state.
/datum/unit_test/ai_api_engineering/pipe_links/vents

/datum/unit_test/ai_api_engineering/pipe_links/vents/Run()
	. = ..()
	build_row()
	var/datum/ai_api_tool/awareness/engineering/pipe_trace/vents/vents_tool = allocate(/datum/ai_api_tool/awareness/engineering/pipe_trace/vents)
	var/datum/ai_api_tool_result/result = vents_tool.describe_vents(pump, null, 2, null, 1)
	TEST_ASSERT(!result.is_error && findtext(result.text, "([vent.x],[vent.y])") && findtext(result.text, "releasing"), "pipe_vents must list the vent with its position and state: [result.text]")
	var/datum/ai_api_tool_result/input_side = vents_tool.describe_vents(pump, null, 1, null, 1)
	TEST_ASSERT(input_side.is_error, "The input side has no vents and must say so: [input_side.text]")

/// A row of two pumps joined by a straight run of pipes, the setup of the layout tests.
/datum/unit_test/ai_api_engineering/pipe_layout
	/// The pumps at the ends.
	var/list/obj/machinery/atmospherics/components/binary/pump/pumps = list()
	/// The pipes between them, west to east.
	var/list/obj/machinery/atmospherics/pipe/smart/manifold4w/pipes = list()

/// Places pump, three pipes and a pump in a row from the bottom left of the test room and builds the network of the pipes.
/datum/unit_test/ai_api_engineering/pipe_layout/proc/build_run()
	var/turf/origin = run_loc_floor_bottom_left
	var/list/devices = list()
	for(var/offset in 0 to 4)
		var/turf/place = locate(origin.x + offset, origin.y, origin.z)
		if(offset == 0 || offset == 4)
			var/obj/machinery/atmospherics/components/binary/pump/pump = allocate(/obj/machinery/atmospherics/components/binary/pump, place)
			pump.setDir(EAST)
			pump.set_init_directions()
			pumps += pump
			devices += pump
		else
			var/obj/machinery/atmospherics/pipe/smart/manifold4w/pipe = allocate(/obj/machinery/atmospherics/pipe/smart/manifold4w, place)
			pipes += pipe
			devices += pipe
	for(var/obj/machinery/atmospherics/device as anything in devices)
		device.atmos_init()
	var/datum/pipenet/network = new
	network.build_pipenet_blocking(pipes[1])

/// Checks that a straight run of pipes between two pumps is one segment with no open end.
/datum/unit_test/ai_api_engineering/pipe_layout/straight

/datum/unit_test/ai_api_engineering/pipe_layout/straight/Run()
	. = ..()
	build_run()
	var/datum/ai_api_tool/awareness/engineering/pipe_trace/layout/layout_tool = allocate(/datum/ai_api_tool/awareness/engineering/pipe_trace/layout)
	var/datum/ai_api_tool_result/result = layout_tool.describe_layout(pipes[2], null, null, 1)
	var/obj/machinery/atmospherics/components/binary/pump/west_pump = pumps[1]
	var/obj/machinery/atmospherics/components/binary/pump/east_pump = pumps[2]
	TEST_ASSERT(!result.is_error, "Laying out a run must succeed: [result.text]")
	var/west_to_east = "([west_pump.x],[west_pump.y])->([east_pump.x],[east_pump.y]) east"
	var/east_to_west = "([east_pump.x],[east_pump.y])->([west_pump.x],[west_pump.y]) west"
	TEST_ASSERT(findtext(result.text, west_to_east) || findtext(result.text, east_to_west), "A straight run must be one segment from pump to pump: [result.text]")
	TEST_ASSERT(!findtext(result.text, "OPEN END at"), "A closed run must have no open end: [result.text]")
	TEST_ASSERT(findtext(result.text, west_pump.name), "The pumps at the ends must be named: [result.text]")

/// Checks that a pipe taken out of the run leaves an open end where it was.
/datum/unit_test/ai_api_engineering/pipe_layout/removed_pipe

/datum/unit_test/ai_api_engineering/pipe_layout/removed_pipe/Run()
	. = ..()
	build_run()
	var/obj/machinery/atmospherics/pipe/smart/manifold4w/middle = pipes[2]
	var/obj/machinery/atmospherics/pipe/smart/manifold4w/west_pipe = pipes[1]
	var/turf/gap = get_turf(middle)
	qdel(middle)
	var/datum/ai_api_tool/awareness/engineering/pipe_trace/layout/layout_tool = allocate(/datum/ai_api_tool/awareness/engineering/pipe_trace/layout)
	var/datum/ai_api_tool_result/result = layout_tool.describe_layout(west_pipe, null, null, 1)
	TEST_ASSERT(!result.is_error, "Laying out a broken run must succeed: [result.text]")
	TEST_ASSERT(findtext(result.text, "OPEN END at ([west_pipe.x],[west_pipe.y]) facing east"), "The pipe beside the gap must show an open end facing it, gap at ([gap.x],[gap.y]): [result.text]")
