/// How long a model change takes to finish, in deciseconds: the borg is locked down until then.
#define WIRES_TEST_MODEL_WAIT (5 SECONDS)
/// Longer than a cyborg's click cooldown, in deciseconds.
#define WIRES_TEST_CLICK_WAIT (2 SECONDS)

/// A brain that is always allowed to act, so the wire tool can run against a cyborg without a request.
/datum/ai_api_brain/borg_wires_test_brain

/datum/ai_api_brain/borg_wires_test_brain/can_act()
	return TRUE

/// Creates an engineering cyborg holding its screwdriver, wirecutters and multitool, with the screwdriver active.
/datum/unit_test/proc/allocate_wire_borg(turf/spot)
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, spot)
	borg.model.transform_to(/obj/item/robot_model/engineering)
	sleep(WIRES_TEST_MODEL_WAIT)
	var/obj/item/screwdriver = locate(/obj/item/screwdriver) in borg.model.modules
	var/obj/item/cutters = locate(/obj/item/wirecutters) in borg.model.modules
	var/obj/item/multitool = locate(/obj/item/multitool) in borg.model.modules
	TEST_ASSERT_NOTNULL(screwdriver, "The engineering model must hold a screwdriver.")
	TEST_ASSERT_NOTNULL(cutters, "The engineering model must hold wirecutters.")
	TEST_ASSERT_NOTNULL(multitool, "The engineering model must hold a multitool.")
	TEST_ASSERT(borg.activate_module(cutters), "The wirecutters must go into a module slot.")
	TEST_ASSERT(borg.activate_module(multitool), "The multitool must go into a module slot.")
	TEST_ASSERT(borg.activate_module(screwdriver), "The screwdriver must go into a module slot.")
	borg.select_module(borg.held_items.Find(screwdriver))
	TEST_ASSERT_EQUAL(borg.module_active, screwdriver, "The screwdriver must be the active item.")
	return borg

/// Cuts the AI wire of a real airlock, lists it as cut with the tool, mends it with the tool and checks the AI regains control.
/datum/unit_test/ai_api_cyborg_wires_repair_ai_wire

/datum/unit_test/ai_api_cyborg_wires_repair_ai_wire/Run()
	var/turf/borg_spot = run_loc_floor_bottom_left
	var/turf/door_spot = get_step(borg_spot, EAST)
	var/mob/living/silicon/robot/borg = allocate_wire_borg(borg_spot)
	var/obj/machinery/door/airlock/airlock = allocate(/obj/machinery/door/airlock, door_spot)
	var/datum/ai_api_brain/borg_wires_test_brain/brain = allocate(/datum/ai_api_brain/borg_wires_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/wires/tool = allocate(/datum/ai_api_tool/borg_action/wires)
	var/ai_color = airlock.wires.get_color_of_wire(WIRE_AI)
	TEST_ASSERT_NOTNULL(ai_color, "The airlock must have an AI wire.")
	var/target = "[door_spot.x],[door_spot.y]"
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("target" = target, "action" = AI_API_WIRES_ACTION_LIST))
	TEST_ASSERT(result.is_error, "Listing with the panel shut must fail.")
	result = tool.execute(brain, list("target" = target, "action" = AI_API_WIRES_ACTION_PANEL_OPEN))
	TEST_ASSERT(!result.is_error, "Opening the panel must work: [result.text]")
	TEST_ASSERT(airlock.panel_open, "The screwdriver click must open the panel.")
	airlock.wires.cut(WIRE_AI)
	TEST_ASSERT(airlock.aiControlDisabled, "Cutting the AI wire must cut AI control.")
	result = tool.execute(brain, list("target" = target, "action" = AI_API_WIRES_ACTION_LIST))
	TEST_ASSERT(!result.is_error, "Listing must work with the panel open: [result.text]")
	TEST_ASSERT(findtext(result.text, "[ai_color]: CUT"), "The list must show the AI wire's colour as cut: [result.text]")
	result = tool.execute(brain, list("target" = target, "action" = AI_API_WIRES_ACTION_MEND, "wire" = ai_color))
	TEST_ASSERT(!result.is_error, "Mending with held wirecutters must work: [result.text]")
	TEST_ASSERT(!airlock.wires.is_cut(WIRE_AI), "The AI wire must be mended.")
	TEST_ASSERT_EQUAL(airlock.aiControlDisabled, 0, "Mending must restore AI control.")
	TEST_ASSERT(airlock.canAIControl(), "The AI must control the door again.")
	result = tool.execute(brain, list("target" = target, "action" = AI_API_WIRES_ACTION_MEND, "wire" = ai_color))
	TEST_ASSERT(result.is_error, "Mending a wire that is not cut must fail with an explanation: [result.text]")
	sleep(WIRES_TEST_CLICK_WAIT) // The cyborg's click cooldown from opening the panel.
	result = tool.execute(brain, list("target" = target, "action" = AI_API_WIRES_ACTION_PANEL_CLOSE))
	TEST_ASSERT(!result.is_error && !airlock.panel_open, "Closing the panel must work: [result.text]")

/// Checks that the wire actions fail with an explanation when the target, tool or colour is wrong.
/datum/unit_test/ai_api_cyborg_wires_errors

/datum/unit_test/ai_api_cyborg_wires_errors/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/borg_wires_test_brain/brain = allocate(/datum/ai_api_brain/borg_wires_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/wires/tool = allocate(/datum/ai_api_tool/borg_action/wires)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("target" = "nothing", "action" = "explode"))
	TEST_ASSERT(result.is_error && findtext(result.text, "Usage"), "A bad action must explain the usage: [result.text]")
	result = tool.execute(brain, list("action" = AI_API_WIRES_ACTION_LIST))
	TEST_ASSERT(result.is_error && findtext(result.text, "Usage"), "A missing target must explain the usage: [result.text]")
	var/turf/far_spot = run_loc_floor_top_right
	var/obj/machinery/door/airlock/airlock = allocate(/obj/machinery/door/airlock, far_spot)
	result = tool.execute(brain, list("target" = "[far_spot.x],[far_spot.y]", "action" = AI_API_WIRES_ACTION_PANEL_OPEN))
	TEST_ASSERT(result.is_error, "A door out of reach or sight must be refused: [result.text]")
	TEST_ASSERT(!airlock.panel_open, "A refused action must not open the panel.")

#undef WIRES_TEST_MODEL_WAIT
#undef WIRES_TEST_CLICK_WAIT
