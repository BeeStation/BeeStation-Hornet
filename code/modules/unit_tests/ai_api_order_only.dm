/// Checks that dangerous (AI-order-only) needs are never offered to a cyborg and cannot be taken, while a safe need still is.
/datum/unit_test/ai_api_needs_order_only

/datum/unit_test/ai_api_needs_order_only/Run()
	var/datum/ai_api_needs_board/board = new
	var/obj/item/safe_target = allocate(/obj/item, run_loc_floor_bottom_left)
	var/obj/item/danger_target = allocate(/obj/item, run_loc_floor_bottom_left)
	var/datum/ai_api_need/safe = board.add_need(AI_API_NEED_ENGINEERING, "Fix the lamp", safe_target, list())
	var/datum/ai_api_need/danger = board.add_need(AI_API_NEED_ENGINEERING, "Set up the supermatter", danger_target, list(), ai_order_only = TRUE)
	var/list/offered = board.get_open_needs("Engineering", run_loc_floor_bottom_left)
	TEST_ASSERT(safe in offered, "A safe need must still be offered.")
	TEST_ASSERT(!(danger in offered), "An AI-order-only need must not be offered to a cyborg.")
	var/datum/ai_api_tool/borg_action/take_need/tool = new
	TEST_ASSERT(isnull(tool.get_order_only_refusal(safe)), "A safe need must be takeable.")
	var/datum/ai_api_tool_result/refusal = tool.get_order_only_refusal(danger)
	TEST_ASSERT(refusal?.is_error && findtext(refusal.text, "only your AI may order"), "An AI-order-only need must be refused with a note that the AI orders it.")
	qdel(tool)

/// Checks that the low power event fires below the threshold only, and at most once per repeat time.
/datum/unit_test/ai_api_power_low_event

/datum/unit_test/ai_api_power_low_event/Run()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	TEST_ASSERT(!brain.report_low_power(AI_API_POWER_LOW_PERCENT), "Power at the threshold is not low.")
	TEST_ASSERT(!brain.report_low_power(null), "No SMES must not raise an event.")
	TEST_ASSERT_EQUAL(length(brain.events), 0, "No event must be queued above the threshold.")
	TEST_ASSERT(brain.report_low_power(AI_API_POWER_LOW_PERCENT - 1), "Power below the threshold must raise the event.")
	TEST_ASSERT_EQUAL(length(brain.events), 1, "One event must be queued.")
	TEST_ASSERT(!brain.report_low_power(0), "A second low reading inside the repeat time must be quiet.")
	brain.last_low_power_time = world.time - AI_API_POWER_LOW_REPEAT - 1
	TEST_ASSERT(brain.report_low_power(0), "A low reading after the repeat time must raise the event again.")
