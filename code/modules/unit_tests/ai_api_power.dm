/// Name that nothing in the test room has.
#define AI_API_POWER_TEST_UNKNOWN "zzz no such thing"
/// Invisibility of a cable lying on plating, in plain sight.
#define AI_API_POWER_TEST_EXPOSED 0
/// How far east of the cyborg the first cable of the gap line lies.
#define AI_API_POWER_TEST_FIRST_STEP 1
/// The empty tile in the line of cable.
#define AI_API_POWER_TEST_GAP_STEP 3
/// How far east of the cyborg the cable after the gap lies.
#define AI_API_POWER_TEST_LAST_STEP 4

/// Spawns a cyborg with a brain pointed at it for the power tool tests. The tools read only the pawn, so the AI brain type serves.
/datum/unit_test/ai_api_power
	abstract_type = /datum/unit_test/ai_api_power
	/// The cyborg the tools act as.
	var/mob/living/silicon/robot/cyborg
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain

/datum/unit_test/ai_api_power/Run()
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	TEST_ASSERT(!QDELETED(cyborg), "A cyborg made for the tests must not delete itself on Initialize.")
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = cyborg

/datum/unit_test/ai_api_power/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	brain?.pawn = null
	return ..()

/// Lays a cable on the tile some steps east of the cyborg, in plain sight, and returns it.
/datum/unit_test/ai_api_power/proc/lay_cable(steps_east)
	var/turf/place = locate(run_loc_floor_bottom_left.x + steps_east, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/obj/structure/cable/cable = allocate(/obj/structure/cable, place)
	cable.invisibility = AI_API_POWER_TEST_EXPOSED
	return cable

/// Runs a tool of the given type and returns its result.
/datum/unit_test/ai_api_power/proc/run_tool(tool_type, list/input)
	var/datum/ai_api_tool/tool = allocate(tool_type)
	return tool.execute(brain, input)

/// Runs a tool and asserts that it refuses with an error whose text contains the hint.
/datum/unit_test/ai_api_power/proc/assert_error(tool_type, list/input, hint)
	var/datum/ai_api_tool_result/result = run_tool(tool_type, input)
	TEST_ASSERT(result.is_error, "[tool_type] must return an error for [json_encode(input)].")
	TEST_ASSERT(findtext(result.text, hint), "[tool_type] error must mention \"[hint]\" but said: [result.text]")

/// Checks that a line of cable with a gap in it shows as two nets with loose ends in cable_scan.
/datum/unit_test/ai_api_power/cable_gap

/datum/unit_test/ai_api_power/cable_gap/Run()
	. = ..()
	lay_cable(AI_API_POWER_TEST_FIRST_STEP)
	lay_cable(AI_API_POWER_TEST_FIRST_STEP + 1)
	lay_cable(AI_API_POWER_TEST_LAST_STEP)
	var/datum/ai_api_tool_result/result = run_tool(/datum/ai_api_tool/awareness/power/cable_scan/cyborg, list())
	TEST_ASSERT(!result.is_error, "cyborg_cable_scan must work for a healthy cyborg: [result.text]")
	TEST_ASSERT(findtext(result.text, "net A") && findtext(result.text, "net B"), "A line of cable with a gap must show two nets, A and B: [result.text]")
	TEST_ASSERT(findtext(result.text, "Loose ends (3)"), "The three cables of a line with a gap are each a loose end: [result.text]")
	var/datum/ai_api_tool_result/again = run_tool(/datum/ai_api_tool/awareness/power/cable_scan/cyborg, list())
	TEST_ASSERT_EQUAL(again.text, result.text, "Net ids must stay the same between scans.")

/// Checks that joining the cable across the gap makes one net with a single pair of loose ends.
/datum/unit_test/ai_api_power/cable_joined

/datum/unit_test/ai_api_power/cable_joined/Run()
	. = ..()
	lay_cable(AI_API_POWER_TEST_FIRST_STEP)
	lay_cable(AI_API_POWER_TEST_FIRST_STEP + 1)
	lay_cable(AI_API_POWER_TEST_GAP_STEP)
	lay_cable(AI_API_POWER_TEST_LAST_STEP)
	var/datum/ai_api_tool_result/result = run_tool(/datum/ai_api_tool/awareness/power/cable_scan/cyborg, list())
	TEST_ASSERT(!result.is_error, "cyborg_cable_scan must work: [result.text]")
	TEST_ASSERT(!findtext(result.text, "net B"), "An unbroken line of cable must be one net: [result.text]")
	TEST_ASSERT(findtext(result.text, "Loose ends (2)"), "An unbroken line has a loose end at each end only: [result.text]")

/// Checks that power_trace on an APC wired by cable lists its net.
/datum/unit_test/ai_api_power/trace_apc

/datum/unit_test/ai_api_power/trace_apc/Run()
	. = ..()
	var/turf/apc_turf = locate(run_loc_floor_bottom_left.x + AI_API_POWER_TEST_FIRST_STEP, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/obj/machinery/power/apc/apc = allocate(/obj/machinery/power/apc, apc_turf, SOUTH, TRUE)
	apc.make_terminal()
	lay_cable(AI_API_POWER_TEST_FIRST_STEP)
	TEST_ASSERT(apc.terminal?.powernet, "The cable on the APC's tile must put its terminal on a net.")
	var/datum/ai_api_tool_result/result = run_tool(/datum/ai_api_tool/awareness/power/trace/cyborg, list("target" = apc.name))
	TEST_ASSERT(!result.is_error, "cyborg_power_trace on a wired APC must work: [result.text]")
	TEST_ASSERT(findtext(result.text, "net A"), "The trace must name the APC's net: [result.text]")
	TEST_ASSERT(findtext(result.text, "1 APCs"), "The trace must list the APC as a consumer: [result.text]")
	TEST_ASSERT(findtext(result.text, "Main grid: NO"), "A net with one APC and no SMES is not the main grid: [result.text]")

/// Checks that an unwired APC is reported as being on no net, with the way to fix it.
/datum/unit_test/ai_api_power/trace_unwired_apc

/datum/unit_test/ai_api_power/trace_unwired_apc/Run()
	. = ..()
	var/turf/apc_turf = locate(run_loc_floor_bottom_left.x + AI_API_POWER_TEST_FIRST_STEP, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/obj/machinery/power/apc/apc = allocate(/obj/machinery/power/apc, apc_turf, SOUTH, TRUE)
	var/datum/ai_api_tool_result/result = run_tool(/datum/ai_api_tool/awareness/power/trace/cyborg, list("target" = apc.name))
	TEST_ASSERT(!result.is_error, "cyborg_power_trace must describe an unwired APC: [result.text]")
	TEST_ASSERT(findtext(result.text, "not on any power net"), "An APC with no terminal is on no net: [result.text]")
	TEST_ASSERT(findtext(result.text, "no terminal"), "The trace must say the APC has no terminal: [result.text]")

/// Checks that the tools refuse unknown targets and bad input, saying what to do instead.
/datum/unit_test/ai_api_power/errors

/datum/unit_test/ai_api_power/errors/Run()
	. = ..()
	assert_error(/datum/ai_api_tool/awareness/power/trace/cyborg, list("target" = AI_API_POWER_TEST_UNKNOWN), "cyborg_move_to")
	assert_error(/datum/ai_api_tool/awareness/power/trace/cyborg, list(), "target")
	assert_error(/datum/ai_api_tool/awareness/power/trace/cyborg, list("target" = "north"), "cable_scan")
	assert_error(/datum/ai_api_tool/awareness/power/cable_scan/cyborg, list("range" = 9999), "range")
	assert_error(/datum/ai_api_tool/awareness/power/solar_status/cyborg, list(), "cyborg_move_to")
	assert_error(/datum/ai_api_tool/awareness/power/solar_status/cyborg, list("name" = AI_API_POWER_TEST_UNKNOWN), "solar")
	cyborg.stat = DEAD
	assert_error(/datum/ai_api_tool/awareness/power/cable_scan/cyborg, list(), "dead")

/// Checks that the AI's tools refuse a brain that plays a cyborg.
/datum/unit_test/ai_api_power/wrong_body

/datum/unit_test/ai_api_power/wrong_body/Run()
	. = ..()
	assert_error(/datum/ai_api_tool/awareness/power/cable_scan, list(), "AI")
	assert_error(/datum/ai_api_tool/awareness/power/trace, list("target" = "here"), "AI")

/// Checks that a cable end under a grille is expected, as it electrifies the grille, and one on bare floor is a loose end.
/datum/unit_test/ai_api_power/grille_cable_end

/datum/unit_test/ai_api_power/grille_cable_end/Run()
	. = ..()
	var/obj/structure/cable/bare = lay_cable(AI_API_POWER_TEST_FIRST_STEP)
	var/obj/structure/cable/under_grille = lay_cable(AI_API_POWER_TEST_LAST_STEP)
	allocate(/obj/structure/grille, get_turf(under_grille))
	var/datum/ai_api_tool/awareness/power/cable_scan/scan_tool = allocate(/datum/ai_api_tool/awareness/power/cable_scan/cyborg)
	TEST_ASSERT(scan_tool.is_loose_end(bare), "A cable end on bare floor must be reported as a loose end.")
	TEST_ASSERT(!scan_tool.is_loose_end(under_grille), "A cable end under a grille must not be reported as a loose end.")
	TEST_ASSERT(ai_api_cable_end_expected(get_turf(under_grille)), "A turf with a grille must expect a cable end.")
	TEST_ASSERT(!ai_api_cable_end_expected(get_turf(bare)), "A bare floor turf must not expect a cable end.")

#undef AI_API_POWER_TEST_UNKNOWN
#undef AI_API_POWER_TEST_EXPOSED
#undef AI_API_POWER_TEST_FIRST_STEP
#undef AI_API_POWER_TEST_GAP_STEP
#undef AI_API_POWER_TEST_LAST_STEP
