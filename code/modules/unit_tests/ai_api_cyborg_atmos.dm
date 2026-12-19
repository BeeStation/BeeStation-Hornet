/// Checks the kind of each inline device the pipe device tool takes, the preview text of each and that anything else has no kind.
/datum/unit_test/ai_api_cyborg_atmos_preview

/datum/unit_test/ai_api_cyborg_atmos_preview/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/list/expected = list(
		/obj/machinery/atmospherics/components/binary/pump = list(AI_API_PIPE_DEVICE_KIND_PUMP, "share their gases"),
		/obj/machinery/atmospherics/components/binary/volume_pump = list(AI_API_PIPE_DEVICE_KIND_VOLUME_PUMP, "share their gases"),
		/obj/machinery/atmospherics/components/binary/passive_gate = list(AI_API_PIPE_DEVICE_KIND_GATE, "share their gases"),
		/obj/machinery/atmospherics/components/binary/valve = list(AI_API_PIPE_DEVICE_KIND_MANUAL_VALVE, "opens the path"),
		/obj/machinery/atmospherics/components/binary/valve/digital = list(AI_API_PIPE_DEVICE_KIND_DIGITAL_VALVE, "opens the path"),
		/obj/machinery/atmospherics/components/trinary/filter = list(AI_API_PIPE_DEVICE_KIND_FILTER, "spread equally between both outputs"),
		/obj/machinery/atmospherics/components/trinary/mixer = list(AI_API_PIPE_DEVICE_KIND_MIXER, "mix ratio is gone"),
	)
	for(var/device_type in expected)
		var/obj/machinery/atmospherics/components/device = allocate(device_type, origin)
		var/list/entry = expected[device_type]
		var/kind = ai_api_pipe_device_kind(device)
		TEST_ASSERT_EQUAL(kind, entry[1], "[device_type] must be the kind [entry[1]].")
		var/text = ai_api_pipe_device_preview_text(device, kind, FALSE, null)
		TEST_ASSERT(findtext(text, entry[2]), "The preview of a [kind] must say '[entry[2]]': [text]")
		TEST_ASSERT(findtext(text, "open-ended") && findtext(text, "do not leak"), "The preview must say open ends do not leak: [text]")
		TEST_ASSERT(findtext(text, "Nothing blocks it now."), "A preview with no blocker must say so: [text]")
	TEST_ASSERT(!ai_api_pipe_device_kind(allocate(/obj/machinery/atmospherics/components/unary/vent_pump, origin)), "A vent is not a supported device.")
	var/obj/machinery/atmospherics/components/binary/valve/valve = allocate(/obj/machinery/atmospherics/components/binary/valve, origin)
	valve.on = TRUE
	TEST_ASSERT(findtext(ai_api_pipe_device_join_text(valve, AI_API_PIPE_DEVICE_KIND_MANUAL_VALVE, TRUE), "no longer be shut"), "An open valve must be said to be unable to shut.")
	var/obj/machinery/atmospherics/components/trinary/filter/filter = allocate(/obj/machinery/atmospherics/components/trinary/filter, origin)
	TEST_ASSERT(findtext(ai_api_pipe_device_dropped_text(filter, AI_API_PIPE_DEVICE_KIND_FILTER), "filtered output"), "A filter replacement must name the dropped side port.")

/// How long a model change takes to finish, in deciseconds: the borg is locked down and half built until then.
#define ATMOS_BORG_TRANSFORM_WAIT (5 SECONDS)

/// A pump between two pipes, an engineering cyborg next to it, and the tool: the setup of the refusal and replace tests.
/datum/unit_test/ai_api_engineering/pipe_links/cyborg_atmos
	abstract_type = /datum/unit_test/ai_api_engineering/pipe_links/cyborg_atmos
	/// The engineering cyborg beside the pump.
	var/mob/living/silicon/robot/borg

/// Builds the row and puts an engineering cyborg north of the pump.
/datum/unit_test/ai_api_engineering/pipe_links/cyborg_atmos/proc/build_scene()
	build_row()
	borg = allocate(/mob/living/silicon/robot, locate(pump.x, pump.y + 1, pump.z))
	borg.model.transform_to(/obj/item/robot_model/engineering)
	sleep(ATMOS_BORG_TRANSFORM_WAIT) // The change finishes asynchronously: a test that ends first leaves a half-built robot behind.

/// Takes the pipe off the pump's input port and fills the pump far above the room's pressure: the game only counts the pressure of a port with no pipe.
/datum/unit_test/ai_api_engineering/pipe_links/cyborg_atmos/proc/pressurise_pump()
	input_pipe.disconnect(pump) // Both sides must forget each other: a one-sided link breaks disconnect() when the pipe is destroyed.
	pump.nodes[1] = null
	for(var/datum/gas_mixture/mix as anything in pump.return_analyzable_air())
		mix.moles[/datum/gas/nitrogen] = 5000
		mix.temperature = T20C

/// Checks the refusals: too far away, a running pump, a pressurised line (and how holofans lift it) and no tools.
/datum/unit_test/ai_api_engineering/pipe_links/cyborg_atmos/refusals

/datum/unit_test/ai_api_engineering/pipe_links/cyborg_atmos/refusals/Run()
	. = ..()
	build_scene()
	var/kind = AI_API_PIPE_DEVICE_KIND_PUMP
	TEST_ASSERT(!ai_api_pipe_device_blocker(borg, pump, kind, AI_API_PIPE_DEVICE_ACTION_REPLACE, FALSE), "A cyborg next to an idle pump with its tools must be free to act.")

	pump.on = TRUE
	var/running = ai_api_pipe_device_blocker(borg, pump, kind, AI_API_PIPE_DEVICE_ACTION_REMOVE, FALSE)
	TEST_ASSERT(findtext(running, "running") && findtext(running, "Turn it off"), "A running pump must be refused with how to fix it: [running]")
	pump.on = FALSE

	pressurise_pump()
	var/pressurised = ai_api_pipe_device_blocker(borg, pump, kind, AI_API_PIPE_DEVICE_ACTION_REMOVE, FALSE)
	TEST_ASSERT(findtext(pressurised, "Equalise or vent") && findtext(pressurised, "contain"), "A pressurised open port must be refused with the fixes: [pressurised || "no refusal given"] (delta [ai_api_pipe_device_pressure_delta(pump)] kPa, nodes [json_encode(list(!!pump.nodes[1], !!pump.nodes[2]))])")
	var/uncovered_text = ai_api_pipe_device_blocker(borg, pump, kind, AI_API_PIPE_DEVICE_ACTION_REMOVE, TRUE)
	TEST_ASSERT(findtext(uncovered_text, "holofan") && findtext(uncovered_text, "([input_pipe.x],[input_pipe.y])"), "Contain with open tiles must name them: [uncovered_text]")
	for(var/turf/open_tile as anything in ai_api_pipe_device_uncovered_tiles(get_turf(pump)))
		allocate(/obj/structure/holosign/barrier/atmos, open_tile)
	TEST_ASSERT(!ai_api_pipe_device_blocker(borg, pump, kind, AI_API_PIPE_DEVICE_ACTION_REMOVE, TRUE), "With every open tile under a holofan, contain must lift the pressure refusal.")
	pump.on = TRUE
	TEST_ASSERT(findtext(ai_api_pipe_device_blocker(borg, pump, kind, AI_API_PIPE_DEVICE_ACTION_REMOVE, TRUE), "running"), "A running pump must be refused even with the gas contained.")
	pump.on = FALSE

	borg.forceMove(locate(pump.x + 4, pump.y + 1, pump.z))
	TEST_ASSERT(findtext(ai_api_pipe_device_blocker(borg, pump, kind, AI_API_PIPE_DEVICE_ACTION_REMOVE, FALSE), "not next to"), "A cyborg that is not adjacent must be told to walk up.")
	borg.forceMove(locate(pump.x, pump.y + 1, pump.z))
	borg.model.modules -= ai_api_cyborg_find_wrench(borg)
	TEST_ASSERT(findtext(ai_api_pipe_device_blocker(borg, pump, kind, AI_API_PIPE_DEVICE_ACTION_REMOVE, FALSE), "no wrench"), "A cyborg with no wrench must be told so.")

/// Checks the coverage check: open sides are listed, a holofan covers one.
/datum/unit_test/ai_api_cyborg_atmos_coverage

/datum/unit_test/ai_api_cyborg_atmos_coverage/Run()
	var/turf/center = run_loc_floor_bottom_left
	var/list/uncovered = ai_api_pipe_device_uncovered_tiles(center)
	TEST_ASSERT(length(uncovered), "The corner of the test room must have an open side.")
	var/turf/first = uncovered[1]
	allocate(/obj/structure/holosign/barrier/atmos, first)
	TEST_ASSERT_EQUAL(length(ai_api_pipe_device_uncovered_tiles(center)), length(uncovered) - 1, "A holofan must cover its tile.")
	TEST_ASSERT(findtext(ai_api_describe_tiles(uncovered), "([first.x],[first.y])"), "The tiles must be named by their coordinates.")

/// Checks the gas check: a vacuum is not clear, normal air is, and the gas check names the tile it found.
/datum/unit_test/ai_api_cyborg_atmos_gas_check

/datum/unit_test/ai_api_cyborg_atmos_gas_check/Run()
	var/turf/tile = run_loc_floor_bottom_left
	var/datum/gas_mixture/air = tile.return_air()
	air.moles.Cut()
	air.temperature = T20C
	var/vacuum_problem = ai_api_tile_air_problem(tile)
	TEST_ASSERT(vacuum_problem && findtext(vacuum_problem, "kPa"), "A vacuum must not count as clear: [vacuum_problem]")
	air.moles[/datum/gas/oxygen] = MOLES_O2STANDARD
	air.moles[/datum/gas/nitrogen] = MOLES_N2STANDARD
	TEST_ASSERT(isnull(ai_api_tile_air_problem(tile)), "Normal air must be clear.")
	TEST_ASSERT_EQUAL(ai_api_gas_job_test(list(tile)), TRUE, "The gas job test must pass on clear air.")
	air.moles[/datum/gas/nitrogen] = 0
	air.moles[/datum/gas/plasma] = 200
	TEST_ASSERT(findtext(ai_api_tiles_air_problem(list(tile)), "([tile.x],[tile.y])"), "Bad air must name the tile.")
	TEST_ASSERT(istext(ai_api_gas_job_test(list(tile))), "The gas job test must give a status while the air is bad.")

/// Checks that replacing a running-free pump with a pipe merges the two pipenets and removes the pump.
/datum/unit_test/ai_api_engineering/pipe_links/cyborg_atmos/replace

/datum/unit_test/ai_api_engineering/pipe_links/cyborg_atmos/replace/Run()
	. = ..()
	build_scene()
	TEST_ASSERT(input_pipe.parent != output_pipe.parent, "The pipes must start on different networks.")
	var/turf/pump_tile = get_turf(pump)
	var/datum/ai_api_tool/awareness/engineering/pipe_device/tool = allocate(/datum/ai_api_tool/awareness/engineering/pipe_device)
	var/datum/ai_api_tool_result/result = tool.do_change(borg, pump, AI_API_PIPE_DEVICE_KIND_PUMP, AI_API_PIPE_DEVICE_ACTION_REPLACE, FALSE)
	TEST_ASSERT(!result.is_error, "The replacement must work: [result.text]")
	TEST_ASSERT(QDELETED(pump), "The pump must come off.")
	TEST_ASSERT(locate(/obj/machinery/atmospherics/pipe/smart) in pump_tile, "A pipe must be laid on the pump's tile.")
	for(var/wait in 1 to 100)
		if(!length(SSair.rebuild_queue) && !length(SSair.expansion_queue))
			break
		sleep(1)
	TEST_ASSERT(input_pipe.parent && input_pipe.parent == output_pipe.parent, "The two pipenets must have merged.")
