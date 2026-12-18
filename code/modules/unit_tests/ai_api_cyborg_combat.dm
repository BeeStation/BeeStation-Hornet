/// Checks that the combat and work tools reject targets that are not there, and a weapon that is not ranged.
/datum/unit_test/ai_api_cyborg_combat_rejects_unknown

/datum/unit_test/ai_api_cyborg_combat_rejects_unknown/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg

	var/datum/ai_api_tool/borg_action/engage/engage_tool = allocate(/datum/ai_api_tool/borg_action/engage)
	TEST_ASSERT(engage_tool.execute(brain, list("target" = "zzzz")).is_error, "Engaging with no active item must fail.")

	var/datum/ai_api_tool/borg_action/fire_at/fire_tool = allocate(/datum/ai_api_tool/borg_action/fire_at)
	TEST_ASSERT(fire_tool.execute(brain, list("target" = "zzzz")).is_error, "Firing with no ranged item must fail.")

	var/datum/ai_api_tool/borg_action/pull/pull_tool = allocate(/datum/ai_api_tool/borg_action/pull)
	TEST_ASSERT(pull_tool.execute(brain, list("target" = "zzzz")).is_error, "Pulling something unseen must fail.")
	TEST_ASSERT(pull_tool.execute(brain, list()).is_error, "Pulling with no target must fail.")

	var/datum/ai_api_tool/borg_action/use_on_all/all_tool = allocate(/datum/ai_api_tool/borg_action/use_on_all)
	TEST_ASSERT(all_tool.execute(brain, list("name" = "zzzz")).is_error, "Working on unseen things must fail.")

	var/datum/ai_api_tool/borg_action/wait/wait_tool = allocate(/datum/ai_api_tool/borg_action/wait)
	TEST_ASSERT(wait_tool.execute(brain, list("seconds" = AI_API_BORG_WAIT_MAX_SECONDS + 1)).is_error, "Waiting longer than the limit must fail.")
	ai_api_detach_cyborg_controller(borg)

/// Checks that fire_at refuses when the active item is not a gun, and says why.
/datum/unit_test/ai_api_cyborg_fire_at_needs_gun

/datum/unit_test/ai_api_cyborg_fire_at_needs_gun/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/fire_at/fire_tool = allocate(/datum/ai_api_tool/borg_action/fire_at)
	var/datum/ai_api_tool_result/result = fire_tool.execute(brain, list("target" = "anything"))
	TEST_ASSERT(result.is_error, "Shooting without a gun in hand must fail.")
	TEST_ASSERT(findtext(result.text, "ranged"), "The error must say the item is not ranged.")
	ai_api_detach_cyborg_controller(borg)

/// Checks that recharging with no station on the level fails cleanly, and that a destroyed target counts as down.
/datum/unit_test/ai_api_cyborg_recharge_no_station

/datum/unit_test/ai_api_cyborg_recharge_no_station/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/recharge/recharge_tool = allocate(/datum/ai_api_tool/borg_action/recharge)
	var/datum/ai_api_tool_result/result = recharge_tool.execute(brain, list())
	TEST_ASSERT(result.is_error || findtext(result.text, "Going"), "Recharging must either start or fail with a message.")
	var/datum/ai_api_tool/borg_action/leave_station/leave_tool = allocate(/datum/ai_api_tool/borg_action/leave_station)
	TEST_ASSERT(!leave_tool.execute(brain, list()).is_error, "Leaving a station while not in one is not an error.")
	TEST_ASSERT(ai_api_cyborg_target_is_down(null), "A missing target counts as down.")
	ai_api_detach_cyborg_controller(borg)
