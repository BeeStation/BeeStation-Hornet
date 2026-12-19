/// Checks that costs recorded under one source add up for that source and are listed dearest first.
/datum/unit_test/ai_api_cost_ledger

/datum/unit_test/ai_api_cost_ledger/Run()
	var/datum/ai_api_cost_ledger/ledger = new
	ledger.record("cheap", 0.5, 100, 10)
	ledger.record("dear", 1, 200, 20)
	ledger.record("cheap", 0.25, 50, 5)
	var/list/data = ledger.get_data()
	TEST_ASSERT_EQUAL(length(data), 2, "Two sources must give two rows.")
	var/list/first = data[1]
	var/list/second = data[2]
	TEST_ASSERT_EQUAL(first["name"], "dear", "The dearest source must be listed first.")
	TEST_ASSERT_EQUAL(second["name"], "cheap", "The cheaper source must be listed second.")
	TEST_ASSERT_EQUAL(second["cost"], 0.75, "Costs under one source must add up.")
	TEST_ASSERT_EQUAL(second["requests"], 2, "Requests under one source must be counted.")
	TEST_ASSERT_EQUAL(second["input_tokens"], 150, "Input tokens under one source must add up.")
	TEST_ASSERT_EQUAL(second["output_tokens"], 15, "Output tokens under one source must add up.")

/// Checks that sources beyond the row cap are summed into one "others" row.
/datum/unit_test/ai_api_cost_ledger/others

/datum/unit_test/ai_api_cost_ledger/others/Run()
	var/datum/ai_api_cost_ledger/ledger = new
	for(var/i in 1 to AI_API_COST_UI_MAX_ROWS + 3)
		ledger.record("agent [i]", 1, 1, 1)
	var/list/data = ledger.get_data()
	TEST_ASSERT_EQUAL(length(data), AI_API_COST_UI_MAX_ROWS + 1, "The rows must be capped, plus one for the others.")
	var/list/last = data[length(data)]
	TEST_ASSERT_EQUAL(last["name"], AI_API_COST_UI_OTHERS_NAME, "The last row must be the others.")
	TEST_ASSERT_EQUAL(last["requests"], 3, "The others row must sum the sources beyond the cap.")

/// Checks that the cost line to the owner is off by default.
/datum/unit_test/ai_api_cost_ledger/quiet_default

/datum/unit_test/ai_api_cost_ledger/quiet_default/Run()
	TEST_ASSERT(!initial(SSai_api.show_cost_to_owner), "Cost lines must not go to the owner's chat unless the owner turns them on.")

/// Checks that a pending reminder shows up in the brain's active items with its time left.
/datum/unit_test/ai_api_cost_ledger/reminder_item

/datum/unit_test/ai_api_cost_ledger/reminder_item/Run()
	var/datum/ai_api_brain/brain = allocate(/datum/ai_api_brain)
	brain.reminders += list(list("check the engine", world.time + 30 SECONDS))
	var/list/items = brain.get_active_items()
	TEST_ASSERT_EQUAL(length(items), 1, "A pending reminder must be listed once.")
	var/list/item = items[1]
	TEST_ASSERT_EQUAL(item["kind"], AI_API_ACTIVE_KIND_REMINDER, "The item must be a reminder.")
	TEST_ASSERT_EQUAL(item["label"], "check the engine", "The item must carry the note.")
	TEST_ASSERT_EQUAL(item["ends_in"], 30, "The item must say how many seconds are left.")
