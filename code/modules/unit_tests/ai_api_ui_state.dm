/// Checks what interface actions report about a real atmos pump. The test map has no cameras, so the tools themselves cannot reach it: the change report is checked on the pump's own data and ui_act.
/datum/unit_test/ai_api_ui_state
	/// The pump under test.
	var/obj/machinery/atmospherics/components/binary/pump/pump
	/// The cyborg pressing the buttons, so ui_act runs through a real tgui as the tools do.
	var/mob/living/silicon/robot/presser

/datum/unit_test/ai_api_ui_state/Run()
	pump = allocate(/obj/machinery/atmospherics/components/binary/pump, run_loc_floor_bottom_left)
	pump.on = FALSE
	pump.set_machine_stat(pump.machine_stat & ~NOPOWER)
	presser = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_ui_changes/changes = allocate(/datum/ai_api_ui_changes)
	var/list/before = read_flat()
	press_action("power", list())
	var/list/after = read_flat()
	var/text = changes.describe("power", before, after).Join("\n")
	TEST_ASSERT(findtext(text, "on: false -> true"), "Powering the pump must report on: false -> true, got: [text]")
	TEST_ASSERT(findtext(text, "now ON"), "A toggle must say what state it left: [text]")
	press_action("power", list())
	text = changes.describe("power", after, read_flat()).Join("\n")
	TEST_ASSERT(findtext(text, "now OFF"), "The second press must report OFF: [text]")
	check_idempotent_and_no_change(changes)

/// A no-change read is reported as such, and the set-power decision does nothing when the state already matches.
/datum/unit_test/ai_api_ui_state/proc/check_idempotent_and_no_change(datum/ai_api_ui_changes/changes)
	var/list/same = read_flat()
	var/text = changes.describe("pressure", same, read_flat()).Join("\n")
	TEST_ASSERT_EQUAL(text, AI_API_UI_NO_CHANGE_TEXT, "An action that changed nothing must say so.")
	TEST_ASSERT(!changes.changed, "No change must leave changed FALSE.")
	var/field = changes.find_state_field(same)
	TEST_ASSERT_EQUAL(field, "on", "The pump's on/off field must be found.")
	var/datum/ai_api_tool/awareness/interface/interface_set_power/tool = allocate(/datum/ai_api_tool/awareness/interface/interface_set_power)
	TEST_ASSERT(tool.already_in_state(same, field, FALSE), "Asking for off on an off pump must do nothing.")
	TEST_ASSERT(!tool.already_in_state(same, field, TRUE), "Asking for on on an off pump must press the toggle.")
	press_action("power", list())
	TEST_ASSERT(tool.already_in_state(read_flat(), field, TRUE), "Asking for on on an on pump must do nothing.")
	press_action("power", list())
	press_action("pressure", list("pressure" = 500))
	text = changes.describe("pressure", same, read_flat()).Join("\n")
	TEST_ASSERT(findtext(text, "pressure: "), "A pressure change must be reported: [text]")
	TEST_ASSERT(!findtext(text, "toggles"), "A non-toggle action must not claim to toggle: [text]")

/// Returns the pump's data flattened as the tools do.
/datum/unit_test/ai_api_ui_state/proc/read_flat()
	var/datum/ai_api_ui_pruner/pruner = allocate(/datum/ai_api_ui_pruner)
	pruner.render(pump.ui_data(), AI_API_UI_MAX_DATA_CHARS)
	return pruner.flatten(pruner.last_structure)

/// Runs one of the pump's actions through the same bridge interface_action uses.
/datum/unit_test/ai_api_ui_state/proc/press_action(action, list/params)
	var/list/outcome = GLOB.ai_api_ui_bridge.run_action(presser, pump, action, params)
	TEST_ASSERT(!outcome["refused"], "The cyborg must be able to run [action] on the pump: [outcome["refused"]]")
