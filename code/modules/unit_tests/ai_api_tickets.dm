/// Checks the help ticket limits and that a clientless AI can open tickets. Restores the global ticket book afterwards.
/datum/unit_test/ai_api_tickets
	var/datum/ai_api_ticket_book/saved_book

/datum/unit_test/ai_api_tickets/Run()
	saved_book = GLOB.ai_api_tickets
	GLOB.ai_api_tickets = new
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	var/datum/ai_api_tool/ticket/mentor_help/mentor_tool = allocate(/datum/ai_api_tool/ticket/mentor_help)
	var/datum/ai_api_tool/ticket/admin_help/admin_tool = allocate(/datum/ai_api_tool/ticket/admin_help)

	var/datum/ai_api_tool_result/result = admin_tool.execute(brain, list("kind" = "not_a_kind", "message" = "hello"))
	TEST_ASSERT(result.is_error, "An unknown ticket kind must be rejected.")
	TEST_ASSERT_EQUAL(length(GLOB.ai_api_tickets.tickets), 0, "A rejected ticket must not be stored.")

	// No client and no mob: this must not runtime.
	result = mentor_tool.execute(brain, list("question" = "How do I build a borg?"))
	TEST_ASSERT(!result.is_error, "A clientless brain should be able to open a mentor ticket.")
	TEST_ASSERT_EQUAL(length(GLOB.ai_api_tickets.tickets), 1, "The ticket should be stored.")

	result = mentor_tool.execute(brain, list("question" = "Again?"))
	TEST_ASSERT(result.is_error, "A second open mentor ticket must be refused.")

	result = admin_tool.execute(brain, list("kind" = AI_API_TICKET_KIND_BUG, "message" = "I am stuck."))
	TEST_ASSERT(result.is_error, "The cooldown must stop a ticket of another type.")

	// Move the first ticket out of the cooldown and past its expiry: the AI may open tickets again.
	var/datum/ai_api_ticket/first = GLOB.ai_api_tickets.tickets[1]
	first.created_at -= AI_API_TICKET_EXPIRY + 1
	result = admin_tool.execute(brain, list("kind" = AI_API_TICKET_KIND_REPORT, "message" = "Someone is griefing."))
	TEST_ASSERT(!result.is_error, "An expired ticket and a finished cooldown should allow a new ticket.")

/datum/unit_test/ai_api_tickets/Destroy()
	GLOB.ai_api_tickets = saved_book
	return ..()
