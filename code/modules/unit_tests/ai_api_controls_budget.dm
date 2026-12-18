/// A silicon with a brain pointed at it, and a button on the silicon's own tile, for the control budget and visibility tests.
/datum/unit_test/ai_api_controls_budget
	/// The cyborg the tools act as: it needs no camera network to see.
	var/mob/living/silicon/robot/cyborg

/// Checks that the control budget allows a burst as large as the budget and then refuses with the seconds to wait.
/datum/unit_test/ai_api_controls_budget/Run()
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	for(var/i in 1 to AI_API_CONTROL_BUDGET)
		TEST_ASSERT_NULL(cyborg.ai_api_spend_control_action(), "Action [i] of a burst within the budget must be allowed.")
	var/refusal = cyborg.ai_api_spend_control_action()
	TEST_ASSERT(istext(refusal), "An action beyond the budget must be refused.")
	TEST_ASSERT(findtext(refusal, "Wait"), "The refusal must say how long to wait: [refusal]")
	cyborg.ai_api_control_times.Cut()
	TEST_ASSERT_NULL(cyborg.ai_api_spend_control_action(), "The budget must be usable again once the old actions are gone.")

/// Checks that get_visible finds a thing on the viewer's own tile, which get_dist measures as -1.
/datum/unit_test/ai_api_controls_budget/own_tile

/datum/unit_test/ai_api_controls_budget/own_tile/Run()
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/obj/machinery/button/button = allocate(/obj/machinery/button, run_loc_floor_bottom_left)
	button.machine_stat &= ~(NOPOWER | BROKEN)
	var/datum/ai_api_tool/awareness/control/tool = allocate(/datum/ai_api_tool/awareness/control)
	var/list/visible = tool.get_visible(cyborg, /obj/machinery/button)
	var/found = FALSE
	for(var/label in visible) // The list maps each label to its thing.
		found ||= visible[label] == button
	TEST_ASSERT(found, "A button on the viewer's own tile must be found by get_visible.")

/// Checks that turret_control reads a panel on the viewer's own tile and rejects an action it does not have.
/datum/unit_test/ai_api_controls_budget/turret_read

/datum/unit_test/ai_api_controls_budget/turret_read/Run()
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/obj/machinery/turretid/panel = allocate(/obj/machinery/turretid, run_loc_floor_bottom_left)
	panel.machine_stat &= ~(NOPOWER | BROKEN)
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = cyborg
	var/datum/ai_api_tool/awareness/control/turret_control/tool = allocate(/datum/ai_api_tool/awareness/control/turret_control)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("panel" = panel.name))
	TEST_ASSERT(!result.is_error, "Reading a panel in view must work: [result.text]")
	TEST_ASSERT(findtext(result.text, "turrets"), "The result must describe the panel's turrets: [result.text]")
	result = tool.execute(brain, list("panel" = panel.name, "action" = "zzz no such thing"))
	TEST_ASSERT(result.is_error, "An unknown action must be rejected.")
	TEST_ASSERT(panel.enabled, "A rejected action must not change the panel.")
	brain.pawn = null
