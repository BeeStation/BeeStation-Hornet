/// Spawns a cyborg with an air alarm, a vent and a scrubber beside it, for the tests of handles in interfaces and of the air_alarm tool. A cyborg sees without cameras.
/datum/unit_test/ai_api_ui_refs_base
	abstract_type = /datum/unit_test/ai_api_ui_refs_base
	/// The cyborg the tools act as.
	var/mob/living/silicon/robot/cyborg
	/// The brain that plays it. The tools only read its pawn and its handles, so the AI brain type serves.
	var/datum/ai_api_brain/ai/brain
	/// The handles of the brain.
	var/datum/ai_api_handle_table/table
	/// The air alarm east of the cyborg.
	var/obj/machinery/airalarm/alarm
	/// A vent of the alarm's area.
	var/obj/machinery/atmospherics/components/unary/vent_pump/vent
	/// A scrubber of the alarm's area.
	var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber

/datum/unit_test/ai_api_ui_refs_base/Run()
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = cyborg
	cyborg.ai_api_brain = brain
	table = brain.get_handles()
	alarm = allocate(/obj/machinery/airalarm, get_step(run_loc_floor_bottom_left, EAST))
	alarm.set_machine_stat(alarm.machine_stat & ~NOPOWER)
	alarm.set_is_operational(TRUE)
	vent = allocate(/obj/machinery/atmospherics/components/unary/vent_pump, get_step(run_loc_floor_bottom_left, NORTH))
	scrubber = allocate(/obj/machinery/atmospherics/components/unary/vent_scrubber, get_step(get_step(run_loc_floor_bottom_left, NORTH), NORTH))
	for(var/obj/machinery/atmospherics/components/unary/device as anything in list(vent, scrubber))
		SSair.stop_processing_machine(device) // No pipes are attached, so the device must not run atmos.

/datum/unit_test/ai_api_ui_refs_base/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	cyborg?.ai_api_brain = null
	brain?.pawn = null
	return ..()

/// Returns a session of the brain with the alarm's interface data read into it.
/datum/unit_test/ai_api_ui_refs_base/proc/open_alarm_session()
	var/datum/ai_api_ui_session/session = allocate(/datum/ai_api_ui_session)
	session.handles = table
	session.open(alarm)
	session.note_refs(alarm.ui_data(cyborg))
	return session

/// Checks that refs in interface data are shown as handles, and that a handle in params goes back to the real ref.
/datum/unit_test/ai_api_ui_refs_base/refs_become_handles

/datum/unit_test/ai_api_ui_refs_base/refs_become_handles/Run()
	. = ..()
	var/datum/ai_api_ui_session/session = open_alarm_session()
	var/vent_handle = session.get_handle_for_ref(REF(vent))
	TEST_ASSERT(ai_api_looks_like_handle(vent_handle), "The vent's ref in the data must have a handle, was [vent_handle].")
	TEST_ASSERT_EQUAL(table.resolve(vent_handle), vent, "The handle table must hold the vent.")
	var/datum/ai_api_ui_pruner/pruner = allocate(/datum/ai_api_ui_pruner)
	pruner.session = session
	var/text = pruner.render(alarm.ui_data(cyborg), AI_API_UI_MAX_DATA_CHARS)
	TEST_ASSERT(!findtext(text, "0x"), "No game ref may reach the model: [text]")
	TEST_ASSERT(findtext(text, vent_handle), "The vent's handle must be in the data: [text]")
	var/datum/ai_api_ui_params/checker = allocate(/datum/ai_api_ui_params)
	TEST_ASSERT_NULL(checker.validate(list("ref" = vent_handle, "val" = 1), list("ref", "val"), FALSE, session), "A handle of a device in the data must be accepted.")
	TEST_ASSERT_EQUAL(checker.clean["ref"], REF(vent), "The handle must go back to the real ref.")

/// Checks that refs written by the model are refused, and that handles of things the interface never showed are refused with the list of its devices.
/datum/unit_test/ai_api_ui_refs_base/model_refs_refused

/datum/unit_test/ai_api_ui_refs_base/model_refs_refused/Run()
	. = ..()
	var/datum/ai_api_ui_session/session = open_alarm_session()
	var/real_ref = REF(vent)
	var/bare_ref = copytext(real_ref, 2, length(real_ref))
	for(var/raw in list(real_ref, bare_ref, "x [real_ref]"))
		var/datum/ai_api_ui_params/checker = allocate(/datum/ai_api_ui_params)
		var/problem = checker.validate(list("ref" = raw), list("ref"), FALSE, session)
		TEST_ASSERT(findtext(problem, "#handle"), "A raw ref [raw] must be refused and point to the #handle, was: [problem]")
	var/datum/ai_api_ui_params/other_checker = allocate(/datum/ai_api_ui_params)
	var/stranger = table.issue(cyborg)
	var/problem = other_checker.validate(list("ref" = stranger), list("ref"), FALSE, session)
	TEST_ASSERT(findtext(problem, "No device [stranger] in this interface"), "A handle the interface never showed must be refused: [problem]")
	TEST_ASSERT(findtext(problem, session.get_handle_for_ref(REF(scrubber))), "The refusal must list the devices it does have: [problem]")

/// Checks every spelling of a yes or no the tools accept.
/datum/unit_test/ai_api_ui_refs_base/lenient_booleans

/datum/unit_test/ai_api_ui_refs_base/lenient_booleans/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/interface/air_alarm/tool = allocate(/datum/ai_api_tool/awareness/interface/air_alarm)
	for(var/yes in list(TRUE, 1, "1", "true", "TRUE", "on", "Yes", " yes "))
		var/truth = tool.get_bool_arg(list("v" = yes), "v")
		TEST_ASSERT(!isnull(truth) && truth, "[yes] must read as true.")
	for(var/no in list(FALSE, 0, "0", "false", "Off", "no"))
		var/result = tool.get_bool_arg(list("v" = no), "v")
		TEST_ASSERT(!isnull(result) && !result, "[no] must read as false.")
	for(var/junk in list(2, -1, "maybe", "", list(1)))
		TEST_ASSERT_NULL(tool.get_bool_arg(list("v" = junk), "v"), "[junk] is no yes or no.")
	TEST_ASSERT_EQUAL(tool.get_bool_arg(list(), "v", TRUE), TRUE, "A missing value must give the default.")
	var/datum/ai_api_tool/awareness/interface/interface_set_power/cyborg_test/power_tool = allocate(/datum/ai_api_tool/awareness/interface/interface_set_power/cyborg_test)
	var/datum/ai_api_tool_result/result = power_tool.execute(brain, list("target" = table.issue(vent), "on" = "yes"))
	TEST_ASSERT(!findtext(result.text, "must be true or false"), "interface_set_power must accept \"yes\": [result.text]")
	result = power_tool.execute(brain, list("target" = table.issue(vent), "on" = "banana"))
	TEST_ASSERT(result.is_error && findtext(result.text, "true or false"), "A word that is no yes or no must be refused with the choices: [result.text]")

/// Checks that a note set by a tool is added to its next result once.
/datum/unit_test/ai_api_ui_refs_base/pending_note_added_once

/datum/unit_test/ai_api_ui_refs_base/pending_note_added_once/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/interface/air_alarm/tool = allocate(/datum/ai_api_tool/awareness/interface/air_alarm)
	tool.pending_note = "(eye moved to 3,4)"
	TEST_ASSERT(findtext(tool.success("done").text, "(eye moved to 3,4)"), "The note must reach the result.")
	TEST_ASSERT(!findtext(tool.success("again").text, "eye moved"), "The note must be said once.")

/// Checks that a change deep inside a large list is reported, with the entry named by its handle or id and not by its number.
/datum/unit_test/ai_api_ui_refs_base/changes_in_large_lists

/datum/unit_test/ai_api_ui_refs_base/changes_in_large_lists/Run()
	. = ..()
	var/list/rows = list()
	for(var/i in 1 to 100)
		rows += list(list("id" = "row[i]", "enabled" = 0))
	var/datum/ai_api_tool/awareness/interface/air_alarm/tool = allocate(/datum/ai_api_tool/awareness/interface/air_alarm)
	var/list/before = tool.flatten_data(list("rows" = rows), null)
	rows[90]["enabled"] = 1
	var/list/after = tool.flatten_data(list("rows" = rows), null)
	var/datum/ai_api_ui_changes/changes = allocate(/datum/ai_api_ui_changes)
	var/text = changes.describe("set", before, after).Join("\n")
	TEST_ASSERT(findtext(text, "rows\[row90].enabled: 0 -> 1"), "A change at entry 90 of 100 must be reported by its id: [text]")

/// Checks that air_alarm sets a scrubber to all gases with widenet off and a vent to emit until its pipe is empty, and reports each device with its handle.
/datum/unit_test/ai_api_ui_refs_base/air_alarm_sets_devices

/datum/unit_test/ai_api_ui_refs_base/air_alarm_sets_devices/Run()
	. = ..()
	scrubber.set_widenet(TRUE)
	vent.internal_pressure_bound = ONE_ATMOSPHERE
	vent.pressure_checks = ATMOS_EXTERNAL_BOUND
	var/datum/ai_api_tool/awareness/interface/air_alarm/tool = allocate(/datum/ai_api_tool/awareness/interface/air_alarm)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list(
		"target" = table.issue(alarm),
		"scrubbers" = list("gases" = "all", "widenet" = FALSE),
		"vents" = list("internal_target" = 0, "checks" = "internal", "direction" = "release"),
	))
	TEST_ASSERT(!result.is_error, "air_alarm must work for a cyborg beside the alarm: [result.text]")
	TEST_ASSERT_EQUAL(length(scrubber.filter_types), length(GLOB.meta_gas_info[META_GAS_ID]), "The scrubber must filter every gas: [result.text]")
	TEST_ASSERT(!scrubber.widenet, "Widenet must be off: [result.text]")
	TEST_ASSERT_EQUAL(vent.internal_pressure_bound, 0, "The vent's internal target must be 0: [result.text]")
	TEST_ASSERT_EQUAL(vent.pressure_checks, ATMOS_INTERNAL_BOUND, "The vent must check only its internal pressure: [result.text]")
	TEST_ASSERT(findtext(result.text, table.issue(vent)) && findtext(result.text, table.issue(scrubber)), "Each device must be listed with its handle: [result.text]")
	TEST_ASSERT(findtext(result.text, "all gases") && findtext(result.text, "widenet off") && findtext(result.text, "checks internal"), "The final state must be reported: [result.text]")
	result = tool.execute(brain, list("target" = table.issue(alarm), "scrubbers" = list("gases" = "all", "all_except" = list("n2"))))
	TEST_ASSERT(!(/datum/gas/nitrogen in scrubber.filter_types) && (/datum/gas/plasma in scrubber.filter_types), "all_except must leave out only nitrogen: [result.text]")
	result = tool.execute(brain, list("target" = table.issue(alarm)))
	TEST_ASSERT(!result.is_error && findtext(result.text, "controls 1 vents and 1 scrubbers"), "Without changes the tool must only report: [result.text]")

/// Checks that air_alarm refuses bad arguments and an alarm that refuses silicons, and that the refusal is the alarm's.
/datum/unit_test/ai_api_ui_refs_base/air_alarm_refusals

/datum/unit_test/ai_api_ui_refs_base/air_alarm_refusals/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/interface/air_alarm/tool = allocate(/datum/ai_api_tool/awareness/interface/air_alarm)
	var/alarm_handle = table.issue(alarm)
	TEST_ASSERT(tool.execute(brain, list("target" = alarm_handle, "scrubbers" = list("gases" = list("not_a_gas")))).is_error, "An unknown gas id must be refused.")
	TEST_ASSERT(tool.execute(brain, list("target" = alarm_handle, "vents" = list("checks" = "sideways"))).is_error, "An unknown checks word must be refused.")
	TEST_ASSERT(tool.execute(brain, list("target" = alarm_handle, "vents" = list("internal_target" = -5))).is_error, "A negative pressure must be refused.")
	TEST_ASSERT(tool.execute(brain, list("target" = alarm_handle, "devices" = list(table.issue(cyborg)))).is_error, "A handle that is no device of the alarm must be refused.")
	var/datum/ai_api_tool_result/mode_result = tool.execute(brain, list("target" = alarm_handle, "alarm_mode" = "No such mode"))
	TEST_ASSERT(mode_result.is_error && findtext(mode_result.text, "no mode called"), "An unknown mode must be refused with the modes there are: [mode_result.text]")
	TEST_ASSERT(tool.execute(brain, list("target" = table.issue(vent))).is_error, "A vent is not an air alarm.")
	alarm.aidisabled = TRUE
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("target" = alarm_handle, "scrubbers" = list("gases" = "all")))
	TEST_ASSERT(result.is_error && findtext(result.text, "AI control"), "An alarm with AI control off must refuse and say why: [result.text]")
