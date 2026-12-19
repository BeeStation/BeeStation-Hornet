/// Name that no machine has.
#define AI_API_CLICK_TEST_UNKNOWN "zzz no such thing"

/// Spawns a silicon with a brain pointed at it, and a wall button beside it, for the click tool tests.
/datum/unit_test/ai_api_click_base
	abstract_type = /datum/unit_test/ai_api_click_base
	/// The silicon the tools act as.
	var/mob/living/silicon/silicon
	/// The brain that plays it. The tools only read its pawn, so the AI brain type serves for a cyborg too.
	var/datum/ai_api_brain/ai/brain
	/// A button on the tile east of the silicon, switched on.
	var/obj/machinery/button/button

/// Returns the silicon the tests use. Subtypes make a different one.
/datum/unit_test/ai_api_click_base/proc/make_silicon()
	return allocate_ai_api_test_ai()

/datum/unit_test/ai_api_click_base/Run()
	silicon = make_silicon()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = silicon
	button = allocate(/obj/machinery/button, get_step(run_loc_floor_bottom_left, EAST))
	button.machine_stat &= ~(NOPOWER | BROKEN)

/datum/unit_test/ai_api_click_base/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	brain?.pawn = null
	return ..()

/// Checks that ai_click presses a button and says its look changed.
/datum/unit_test/ai_api_click_base/ai_presses_button

/datum/unit_test/ai_api_click_base/ai_presses_button/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/machine_click/ai_click/tool = allocate(/datum/ai_api_tool/awareness/control/machine_click/ai_click)
	var/before = button.icon_state
	var/datum/ai_api_tool_result/result = tool.click_machine(brain, silicon, button, AI_API_CLICK_PLAIN)
	TEST_ASSERT(!result.is_error, "Clicking a powered button next to the AI must work: [result.text]")
	TEST_ASSERT(button.icon_state != before, "The button must show that it was pressed.")
	TEST_ASSERT(findtext(result.text, "changed"), "The result must say what changed: [result.text]")

/// Checks that a click that changes nothing is an error with a hint, and that an emitter that is not wired refuses.
/datum/unit_test/ai_api_click_base/ai_refused_emitter

/datum/unit_test/ai_api_click_base/ai_refused_emitter/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/machine_click/ai_click/tool = allocate(/datum/ai_api_tool/awareness/control/machine_click/ai_click)
	var/obj/machinery/power/emitter/emitter = allocate(/obj/machinery/power/emitter, get_step(run_loc_floor_bottom_left, NORTH))
	var/datum/ai_api_tool_result/result = tool.click_machine(brain, silicon, emitter, AI_API_CLICK_PLAIN)
	TEST_ASSERT(result.is_error, "An emitter that is not secured and wired must not report success.")
	TEST_ASSERT(!emitter.active, "A refused click must not switch the emitter on.")
	TEST_ASSERT(findtext(result.text, "nothing visible changed"), "The error must say nothing changed: [result.text]")

/// Checks that ai_click rejects a machine that does not exist, an unknown click and a missing click, with a hint.
/datum/unit_test/ai_api_click_base/ai_rejects

/datum/unit_test/ai_api_click_base/ai_rejects/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/machine_click/ai_click/tool = allocate(/datum/ai_api_tool/awareness/control/machine_click/ai_click)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("target" = AI_API_CLICK_TEST_UNKNOWN, "click" = AI_API_CLICK_PLAIN))
	TEST_ASSERT(result.is_error, "ai_click must reject a machine that does not exist.")
	TEST_ASSERT(findtext(result.text, "No machine called"), "The error must say nothing matched: [result.text]")
	result = tool.execute(brain, list("target" = button.name, "click" = AI_API_CLICK_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error, "ai_click must reject a click kind it does not have.")
	TEST_ASSERT(findtext(result.text, AI_API_CLICK_CTRL_SHIFT) && findtext(result.text, AI_API_CLICK_ALT), "The error must list the valid clicks: [result.text]")
	result = tool.execute(brain, list("target" = button.name))
	TEST_ASSERT(result.is_error, "ai_click must reject a missing click.")

/// Checks that a plain click on a machine with an interface sends the model to open_interface and does not click.
/datum/unit_test/ai_api_click_base/ai_interface_redirect

/datum/unit_test/ai_api_click_base/ai_interface_redirect/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/machine_click/ai_click/tool = allocate(/datum/ai_api_tool/awareness/control/machine_click/ai_click)
	var/obj/machinery/portable_atmospherics/canister/canister = allocate(/obj/machinery/portable_atmospherics/canister, get_step(run_loc_floor_bottom_left, NORTH))
	var/datum/ai_api_tool_result/result = tool.click_machine(brain, silicon, canister, AI_API_CLICK_PLAIN)
	TEST_ASSERT(result.is_error, "A plain click on a canister must not be made.")
	TEST_ASSERT(findtext(result.text, "open_interface"), "The error must point to open_interface: [result.text]")

/// The same tests with a cyborg.
/datum/unit_test/ai_api_click_base/cyborg
	abstract_type = /datum/unit_test/ai_api_click_base/cyborg

/datum/unit_test/ai_api_click_base/cyborg/make_silicon()
	var/mob/living/silicon/robot/cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	TEST_ASSERT(!QDELETED(cyborg), "A cyborg made for the tests must not delete itself on Initialize.")
	return cyborg

/// Checks that cyborg_click presses an adjacent button.
/datum/unit_test/ai_api_click_base/cyborg/presses_adjacent_button

/datum/unit_test/ai_api_click_base/cyborg/presses_adjacent_button/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/machine_click/cyborg_click/tool = allocate(/datum/ai_api_tool/awareness/control/machine_click/cyborg_click)
	var/before = button.icon_state
	var/datum/ai_api_tool_result/result = tool.click_machine(brain, silicon, button, AI_API_CLICK_PLAIN)
	TEST_ASSERT(!result.is_error, "A cyborg must be able to press a powered button next to it: [result.text]")
	TEST_ASSERT(button.icon_state != before, "The button must show that it was pressed.")

/// Checks that cyborg_click refuses a button that is not adjacent and an unknown name.
/datum/unit_test/ai_api_click_base/cyborg/refuses_far_and_unknown

/datum/unit_test/ai_api_click_base/cyborg/refuses_far_and_unknown/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/machine_click/cyborg_click/tool = allocate(/datum/ai_api_tool/awareness/control/machine_click/cyborg_click)
	var/obj/machinery/button/far_button = allocate(/obj/machinery/button, run_loc_floor_top_right)
	far_button.machine_stat &= ~(NOPOWER | BROKEN)
	var/before = far_button.icon_state
	var/datum/ai_api_tool_result/result = tool.click_machine(brain, silicon, far_button, AI_API_CLICK_PLAIN)
	TEST_ASSERT(result.is_error, "A cyborg must not click a button it is not next to.")
	TEST_ASSERT_EQUAL(far_button.icon_state, before, "A refused click must not press the button.")
	result = tool.execute(brain, list("target" = AI_API_CLICK_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error && findtext(result.text, "No machine called"), "An unknown machine must give an error that says so: [result.text]")

#undef AI_API_CLICK_TEST_UNKNOWN
