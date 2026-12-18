/**
 * Returns a live AI for AI API tests, at the bottom left test floor.
 *
 * An AI created without a target_ai deletes itself in Initialize, so a stand-in mob is passed as its occupant.
 */
/datum/unit_test/proc/allocate_ai_api_test_ai()
	var/mob/living/carbon/human/consistent/occupant = allocate(/mob/living/carbon/human/consistent)
	return allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, occupant)

/// Model ids used by the tests.
#define AI_API_TEST_SONNET "claude-sonnet-5-5"
#define AI_API_TEST_HAIKU "claude-haiku-5-5"
#define AI_API_TEST_UNKNOWN_MODEL "claude-not-a-real-model"
/// One million tokens, the unit prices are quoted in.
#define AI_API_TEST_MTOK 1000000

/// Checks the cost calculation of the AI API subsystem.
/datum/unit_test/ai_api_cost

/datum/unit_test/ai_api_cost/Run()
	var/cost = SSai_api.calculate_cost(AI_API_TEST_SONNET, list("input_tokens" = AI_API_TEST_MTOK, "output_tokens" = AI_API_TEST_MTOK))
	TEST_ASSERT_APPROX(cost, 12, "Sonnet 5.5 with 1M input and 1M output tokens should cost 12 USD.")

	cost = SSai_api.calculate_cost(AI_API_TEST_SONNET, list("cache_read_input_tokens" = AI_API_TEST_MTOK))
	TEST_ASSERT_APPROX(cost, 0.10, "Sonnet 5.5 with 1M cache read tokens should cost 0.10 USD.")

	// Haiku 5.5 is cheaper per token up to 100k prompt tokens, and costs at least as much per token above that.
	var/cost_below = SSai_api.calculate_cost(AI_API_TEST_HAIKU, list("input_tokens" = 50000))
	TEST_ASSERT_APPROX(cost_below, 0.005, "Haiku 5.5 with 50k input tokens should cost 0.005 USD.")
	var/cost_above = SSai_api.calculate_cost(AI_API_TEST_HAIKU, list("input_tokens" = 200000))
	TEST_ASSERT_APPROX(cost_above, 0.1, "Haiku 5.5 with 200k input tokens is over the 100k threshold and should cost 0.10 USD.")

	// Compaction responses report their real usage only in iterations.
	var/list/compaction_usage = list("input_tokens" = 0, "output_tokens" = 0, "iterations" = list(list("input_tokens" = AI_API_TEST_MTOK, "output_tokens" = AI_API_TEST_MTOK)))
	cost = SSai_api.calculate_cost(AI_API_TEST_SONNET, compaction_usage)
	TEST_ASSERT_APPROX(cost, 12, "Usage iterations must be summed instead of the top-level counts.")

	// When the API splits cache writes by lifetime, 1 hour writes cost twice the input price.
	var/list/split_usage = list("cache_creation" = list("ephemeral_5m_input_tokens" = AI_API_TEST_MTOK, "ephemeral_1h_input_tokens" = AI_API_TEST_MTOK))
	cost = SSai_api.calculate_cost(AI_API_TEST_SONNET, split_usage)
	TEST_ASSERT_APPROX(cost, 6.5, "Sonnet 5.5 cache writes: 1M at 5 minutes (2.50) plus 1M at 1 hour (4.00) should cost 6.50 USD.")

	cost = SSai_api.calculate_cost(AI_API_TEST_UNKNOWN_MODEL, list("input_tokens" = AI_API_TEST_MTOK))
	TEST_ASSERT(isnum(cost) && cost >= 0, "An unknown model must fall back to a valid, non-negative cost.")

/// Checks model names and price lookups.
/datum/unit_test/ai_api_models

/datum/unit_test/ai_api_models/Run()
	TEST_ASSERT_EQUAL(SSai_api.get_model_display_name(AI_API_TEST_SONNET), "Claude Sonnet 5.5", "Sonnet display name is wrong.")
	TEST_ASSERT_EQUAL(SSai_api.get_model_display_name(AI_API_TEST_UNKNOWN_MODEL), AI_API_TEST_UNKNOWN_MODEL, "An unknown model should display as its raw id.")
	var/list/prices = SSai_api.get_prices(AI_API_TEST_UNKNOWN_MODEL)
	TEST_ASSERT_EQUAL(length(prices), 4, "get_prices should always return input, output, cache write and cache read prices.")

/// Checks that requests are refused and settings protected, without touching the network.
/datum/unit_test/ai_api_guards

/datum/unit_test/ai_api_guards/Run()
	var/was_killed = SSai_api.killed
	SSai_api.killed = TRUE
	var/request = SSai_api.send_request(list("model" = AI_API_TEST_SONNET, "max_tokens" = 1, "messages" = list()), null, "unit test")
	SSai_api.killed = was_killed
	TEST_ASSERT_NULL(request, "send_request must return null while the API is killed.")

	// No client exists in unit tests, so every caller counts as a non-owner.
	var/error = SSai_api.set_setting(null, AI_API_SETTING_ENDPOINT, "http://evil.example")
	TEST_ASSERT(error, "set_setting must reject a non-owner changing the endpoint.")
	error = SSai_api.set_setting(null, AI_API_SETTING_MODEL, AI_API_TEST_HAIKU)
	TEST_ASSERT(error, "set_setting must reject a non-owner changing the model.")

/// Checks the activity log ring buffer and key scrubbing.
/datum/unit_test/ai_api_activity_log

/datum/unit_test/ai_api_activity_log/Run()
	var/datum/ai_api_activity_log/log = new()
	for(var/i in 1 to AI_API_ACTIVITY_LOG_CAP + 5)
		log.add("test", AI_API_ACTIVITY_EVENT, "entry [i]")
	TEST_ASSERT_EQUAL(length(log.entries), AI_API_ACTIVITY_LOG_CAP, "The activity log must not grow past its cap.")
	var/datum/ai_api_activity_entry/oldest = log.entries[1]
	TEST_ASSERT_EQUAL(oldest.text, "entry 6", "The oldest entries must be dropped first.")
	var/list/recent = log.get_recent(2, null)
	var/datum/ai_api_activity_entry/newest = recent[1]
	TEST_ASSERT_EQUAL(newest.text, "entry [AI_API_ACTIVITY_LOG_CAP + 5]", "get_recent must return the newest entry first.")
	log.add("test", AI_API_ACTIVITY_ERROR, "x")
	TEST_ASSERT_EQUAL(length(log.get_recent(10, AI_API_ACTIVITY_ERROR)), 1, "get_recent must honour the kind filter.")

	var/datum/ai_api_key/key = new("sk-unit-test-secret")
	var/old_holder = SSai_api.key_holder
	var/old_log = SSai_api.activity_log
	SSai_api.key_holder = key
	SSai_api.activity_log = log
	SSai_api.log_activity("test", AI_API_ACTIVITY_CONTROL, "leaked sk-unit-test-secret here")
	var/datum/ai_api_activity_entry/last = log.entries[length(log.entries)]
	SSai_api.key_holder = old_holder
	SSai_api.activity_log = old_log
	TEST_ASSERT(!findtext(last.text, "sk-unit-test-secret"), "log_activity must scrub the API key.")

#undef AI_API_TEST_SONNET
#undef AI_API_TEST_HAIKU
#undef AI_API_TEST_UNKNOWN_MODEL
#undef AI_API_TEST_MTOK
