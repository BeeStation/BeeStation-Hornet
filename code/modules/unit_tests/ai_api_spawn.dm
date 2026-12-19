/// Checks the roundstart spawn decision of the Claude-controlled AI.
/datum/unit_test/ai_api_spawn_decision

/datum/unit_test/ai_api_spawn_decision/Run()
	TEST_ASSERT(ai_api_should_spawn_roundstart_ai(TRUE, TRUE, FALSE, TRUE), "An active API with an open AI job, no AI and a core should spawn the AI.")
	TEST_ASSERT(!ai_api_should_spawn_roundstart_ai(FALSE, TRUE, FALSE, TRUE), "An inactive API must not spawn the AI.")
	TEST_ASSERT(!ai_api_should_spawn_roundstart_ai(TRUE, FALSE, FALSE, TRUE), "A round without the AI job must not spawn the AI.")
	TEST_ASSERT(!ai_api_should_spawn_roundstart_ai(TRUE, TRUE, TRUE, TRUE), "A player who took the AI job must keep it.")
	TEST_ASSERT(!ai_api_should_spawn_roundstart_ai(TRUE, TRUE, FALSE, FALSE), "Without an AI core landmark there is nowhere to spawn.")

/// Checks the decision that stops players latejoining as AI.
/datum/unit_test/ai_api_latejoin_block

/datum/unit_test/ai_api_latejoin_block/Run()
	TEST_ASSERT(ai_api_blocks_ai_latejoin(TRUE), "Latejoining as AI must be blocked while the API is active.")
	TEST_ASSERT(!ai_api_blocks_ai_latejoin(FALSE), "Latejoining as AI must be allowed while the API is not active.")

/// Checks that the AI job refuses latejoiners while the API is active, using the real latejoin check.
/datum/unit_test/ai_api_latejoin_job_check

/datum/unit_test/ai_api_latejoin_job_check/Run()
	var/datum/job/ai/ai_job = SSjob.get_job(JOB_NAME_AI)
	TEST_ASSERT_NOTNULL(ai_job, "The AI job should exist.")
	if(!SSai_api.is_active())
		TEST_ASSERT(!ai_api_blocks_ai_latejoin(SSai_api.is_active()), "The block must follow the API state.")
		return
	TEST_ASSERT(!ai_job.special_check_latejoin(null), "The AI job must refuse latejoiners while the API is active.")
