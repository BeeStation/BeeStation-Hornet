// Runs every cyborg tool on a cyborg that cannot act. The task tools must refuse, and no tool may runtime.

/// Runs the tools on a cyborg that is locked down.
/datum/unit_test/ai_api_tool_runs_cyborg/active_item/locked_down
	run_slow_tools = FALSE
	expect_refusal = TRUE

/datum/unit_test/ai_api_tool_runs_cyborg/active_item/locked_down/apply_state()
	robot.SetLockdown(TRUE)
	TEST_ASSERT(robot.lockcharge, "The cyborg must be locked down.")

/// Runs the tools on a cyborg with a completely empty battery.
/datum/unit_test/ai_api_tool_runs_cyborg/active_item/out_of_charge
	run_slow_tools = FALSE
	expect_refusal = TRUE

/datum/unit_test/ai_api_tool_runs_cyborg/active_item/out_of_charge/apply_state()
	TEST_ASSERT_NOTNULL(robot.cell, "The cyborg must have a cell.")
	robot.cell.charge = 0

/// Runs the tools on a dead cyborg.
/datum/unit_test/ai_api_tool_runs_cyborg/active_item/dead
	run_slow_tools = FALSE
	expect_refusal = TRUE

/datum/unit_test/ai_api_tool_runs_cyborg/active_item/dead/apply_state()
	robot.stat = DEAD
